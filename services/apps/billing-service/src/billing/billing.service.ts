import { createHash, randomUUID } from 'node:crypto';
import { Injectable, Optional } from '@nestjs/common';
import { BillingAccessService } from './billing-access.service';
import {
  CreditApprovalStatus,
  InvoiceStatus,
  InvoiceType,
  LineSource,
  PaymentAttemptStatus,
  PaymentMethod,
  PaymentStatus,
  Prisma,
} from '../../../../generated/billing-client';
import type { PublicAuthContext } from '@platform';
import { BillingPrismaService } from '../database/prisma.service';
import { BillingDomainException } from '../common/domain.exception';
import { presentInvoice } from './presenter';
import { VnpayGatewayService } from './vnpay-gateway.service';
import type {
  CancelInvoiceDto,
  CreateVnpayAttemptDto,
  CreditDto,
  InvoiceListDto,
  RecordPaymentDto,
  ReasonInvoiceVersionDto,
  RevokeCreditDto,
  VerifyPaymentDto,
} from './dto';
const STAFF = ['RECEPTIONIST', 'ADMIN', 'DOCTOR', 'CLINIC_MANAGER'];
@Injectable()
export class BillingDomainService {
  constructor(
    private readonly db: BillingPrismaService,
    private readonly vnpay: VnpayGatewayService,
    @Optional() private readonly access?: BillingAccessService,
  ) {}
  async get(id: string, auth?: PublicAuthContext) {
    const x = await this.db.invoice.findUnique({
      where: { id },
      include: { lines: true, payment: true, credits: true },
    });
    if (!x) this.fail(404, 'INVOICE_NOT_FOUND', 'Invoice not found');
    if (auth && !STAFF.includes(auth.role) && auth.role !== 'PATIENT')
      this.fail(403, 'FORBIDDEN', 'Staff only');
    if (
      auth?.role === 'PATIENT' &&
      x.patientId !== (await this.patientId(auth))
    )
      this.fail(403, 'FORBIDDEN', 'Invoice belongs to another patient');
    if (auth?.role === 'DOCTOR') await this.assertDoctorInvoice(auth, x);
    return presentInvoice(x);
  }
  async list(q: InvoiceListDto, auth: PublicAuthContext) {
    if (!STAFF.includes(auth.role) && auth.role !== 'PATIENT')
      this.fail(403, 'FORBIDDEN', 'Staff only');
    const patientId =
      auth.role === 'PATIENT' ? await this.patientId(auth) : q.patientId;
    if (auth.role === 'PATIENT' && q.patientId && q.patientId !== patientId)
      this.fail(403, 'FORBIDDEN', 'Invoice belongs to another patient');
    if (auth.role === 'DOCTOR' && !q.appointmentId && !q.encounterId)
      this.fail(403, 'FORBIDDEN', 'Appointment or encounter required');
    const rows = await this.db.invoice.findMany({
      where: {
        ...(patientId ? { patientId } : {}),
        ...(q.appointmentId ? { appointmentId: q.appointmentId } : {}),
        ...(q.encounterId ? { encounterId: q.encounterId } : {}),
        ...(q.type ? { type: q.type } : {}),
        ...(q.status ? { status: q.status } : {}),
      },
      include: { lines: true, payment: true, credits: true },
      orderBy: [{ createdAt: 'desc' }, { id: 'asc' }],
      take: (q.limit ?? 20) + 1,
      ...(q.cursor ? { cursor: { id: q.cursor }, skip: 1 } : {}),
    });
    const items = rows.slice(0, q.limit ?? 20);
    if (auth.role === 'DOCTOR') {
      for (const invoice of items)
        await this.assertDoctorInvoice(auth, invoice);
    }
    return {
      items: items.map(presentInvoice),
      nextPageToken: rows.length > (q.limit ?? 20) ? items.at(-1)?.id : null,
    };
  }
  async createOrGetBase(input: any, key: string) {
    const existing = await this.db.invoice.findUnique({
      where: {
        appointmentId_type: {
          appointmentId: input.appointmentId,
          type: InvoiceType.BASE,
        },
      },
      include: { lines: true, payment: true, credits: true },
    });
    if (existing)
      return {
        invoice: presentInvoice(existing),
        created: false,
        idempotentReplay: true,
      };
    const idem = this.key(key || input.context?.idempotencyKey),
      hash = this.hash(input);
    const replay = await this.replay('base-invoice', idem, hash);
    if (replay)
      return { invoice: replay, created: false, idempotentReplay: true };
    const base = BigInt(input.pricing.baseAmount.amountMinor),
      surcharge = BigInt(input.pricing.rankSurchargeAmount.amountMinor),
      total = BigInt(input.pricing.estimatedTotal.amountMinor);
    if (base + surcharge !== total)
      this.fail(422, 'SNAPSHOT_MISMATCH', 'Pricing mismatch');
    return this.db.$transaction(
      async (tx) => {
        const invoice = await tx.invoice.create({
          data: {
            invoiceNumber: this.number(),
            patientId: input.patientId,
            appointmentId: input.appointmentId,
            type: InvoiceType.BASE,
            status: InvoiceStatus.OPEN,
            currency: 'VND',
            subtotalMinor: total,
            totalMinor: total,
            balanceMinor: total,
            sourceVersion: BigInt(input.appointmentVersion),
            lines: {
              create: [
                {
                  lineNo: 1,
                  source: LineSource.APPOINTMENT_SNAPSHOT,
                  sourceReferenceId: input.appointmentId,
                  serviceId: input.pricing.serviceId,
                  descriptionSnapshot: input.pricing.serviceName,
                  quantity: 1,
                  unitAmountMinor: base,
                  lineAmountMinor: base,
                  priceReferenceId: input.pricing.basePriceId,
                },
                {
                  lineNo: 2,
                  source: LineSource.APPOINTMENT_SNAPSHOT,
                  sourceReferenceId: randomUUID(),
                  serviceId: input.pricing.serviceId,
                  descriptionSnapshot:
                    'Doctor rank surcharge ' + input.pricing.assignedRankCode,
                  quantity: 1,
                  unitAmountMinor: surcharge,
                  lineAmountMinor: surcharge,
                  priceReferenceId: input.pricing.rankSurchargePriceId || null,
                },
              ],
            },
          },
          include: { lines: true, payment: true, credits: true },
        });
        await this.auditOutbox(tx, invoice, 'billing.invoice_issued.v1');
        const body = presentInvoice(invoice);
        await tx.billingIdempotencyRecord.create({
          data: {
            scope: 'base-invoice',
            key: idem,
            requestHash: hash,
            resourceId: invoice.id,
            responseStatus: 201,
            responseBody: body as any,
          },
        });
        return { invoice: body, created: true, idempotentReplay: false };
      },
      { isolationLevel: Prisma.TransactionIsolationLevel.Serializable },
    );
  }
  async recordPayment(
    invoiceId: string,
    dto: RecordPaymentDto,
    auth: PublicAuthContext,
    key?: string,
  ) {
    this.staff(auth);
    const idem = this.key(key),
      hash = this.hash(dto);
    const replay = await this.replay('payment:' + invoiceId, idem, hash);
    if (replay) return replay;
    return this.db.$transaction(async (tx) => {
      await this.lockInvoiceRow(tx, invoiceId);
      const invoice = await tx.invoice.findUnique({
        where: { id: invoiceId },
        include: { payment: true },
      });
      if (!invoice) this.fail(404, 'INVOICE_NOT_FOUND', 'Not found');
      if (
        invoice.version !== dto.expectedInvoiceVersion ||
        invoice.status !== InvoiceStatus.OPEN
      )
        this.fail(409, 'VERSION_CONFLICT', 'Invalid invoice state');
      if (await this.activeVnpayAttempt(tx, invoiceId))
        this.fail(
          409,
          'PAYMENT_ATTEMPT_IN_PROGRESS',
          'A VNPay attempt is already in progress for this invoice',
        );
      if (invoice.payment || BigInt(dto.amountMinor) !== invoice.totalMinor)
        this.fail(422, 'AMOUNT_MUST_EQUAL_TOTAL', 'Full payment required');
      const status =
        dto.method === PaymentMethod.CASH
          ? PaymentStatus.VERIFIED
          : PaymentStatus.RECORDED;
      let payment;
      try {
        payment = await tx.payment.create({
          data: {
            invoiceId,
            method: dto.method,
            status,
            amountMinor: BigInt(dto.amountMinor),
            receivedAt: new Date(dto.receivedAt),
            verifiedAt: status === PaymentStatus.VERIFIED ? new Date() : null,
            reference: dto.manualTransferReference ?? dto.reference,
            recordedBy: auth.userId,
          },
        });
      } catch (error) {
        // Payment references are unique across the entire billing database.
        // A duplicate reference is a caller conflict, not an internal failure.
        const prismaError = error as {
          code?: string;
          meta?: { target?: string[] | string };
        };
        const target = prismaError.meta?.target;
        if (
          prismaError.code === 'P2002' &&
          (Array.isArray(target)
            ? target.includes('reference')
            : String(target ?? '').includes('reference'))
        ) {
          this.fail(
            409,
            'DUPLICATE_PAYMENT_REFERENCE',
            'Payment reference has already been used',
          );
        }
        throw error;
      }
      const updated = await tx.invoice.update({
        where: { id: invoiceId },
        data: {
          status:
            status === PaymentStatus.VERIFIED
              ? InvoiceStatus.PAID
              : InvoiceStatus.PAYMENT_PENDING_VERIFICATION,
          paidMinor:
            status === PaymentStatus.VERIFIED ? invoice.totalMinor : 0n,
          balanceMinor:
            status === PaymentStatus.VERIFIED ? 0n : invoice.totalMinor,
          paidAt: status === PaymentStatus.VERIFIED ? new Date() : null,
          version: { increment: 1 },
        },
        include: { lines: true, payment: true, credits: true },
      });
      await this.auditOutbox(
        tx,
        updated,
        status === PaymentStatus.VERIFIED
          ? 'billing.payment_recorded.v1'
          : 'billing.payment_pending.v1',
        auth.userId,
      );
      const body = {
        invoice: presentInvoice(updated),
        payment: { ...payment, amountMinor: Number(payment.amountMinor) },
      };
      await tx.billingIdempotencyRecord.create({
        data: {
          scope: 'payment:' + invoiceId,
          key: idem,
          requestHash: hash,
          resourceId: payment.id,
          responseStatus: 201,
          responseBody: body as any,
        },
      });
      return body;
    });
  }
  async createVnpayAttempt(
    invoiceId: string,
    dto: CreateVnpayAttemptDto,
    auth: PublicAuthContext,
    key: string | undefined,
    clientIp: string,
  ) {
    this.staff(auth);
    const idem = this.key(key),
      returnPath = this.safeReturnPath(dto.returnPath),
      requestHash = this.hash({
        invoiceId,
        expectedInvoiceVersion: dto.expectedInvoiceVersion,
        returnPath,
      });
    const scope = 'vnpay-attempt:' + invoiceId;
    const replay = await this.replay(scope, idem, requestHash);
    if (replay) return replay;
    const now = new Date(),
      expiresAt = new Date(now.getTime() + this.vnpay.expiryMinutes() * 60_000),
      attemptId = randomUUID(),
      txnRef =
        'MHS' +
        now.getTime().toString(36).toUpperCase() +
        randomUUID().replace(/-/g, '').slice(0, 20).toUpperCase();
    try {
      return await this.db.$transaction(async (tx) => {
        await this.lockInvoiceRow(tx, invoiceId);
        const existing = await tx.billingIdempotencyRecord.findUnique({
          where: { scope_key: { scope, key: idem } },
        });
        if (existing) {
          if (existing.requestHash !== requestHash)
            this.fail(409, 'IDEMPOTENCY_KEY_REUSED', 'Key reused');
          return existing.responseBody;
        }
        const invoice = await tx.invoice.findUnique({
          where: { id: invoiceId },
          include: { payment: true },
        });
        if (!invoice) this.fail(404, 'INVOICE_NOT_FOUND', 'Invoice not found');
        if (invoice.version !== dto.expectedInvoiceVersion)
          this.fail(
            409,
            'VERSION_CONFLICT',
            'Invoice changed; refresh and try again',
          );
        if (
          ![InvoiceStatus.OPEN, InvoiceStatus.OUTSTANDING].some(
            (status: InvoiceStatus) => status === invoice.status,
          ) ||
          invoice.payment ||
          invoice.paidMinor !== 0n ||
          invoice.balanceMinor <= 0n ||
          invoice.balanceMinor !== invoice.totalMinor ||
          invoice.currency.trim() !== 'VND'
        )
          this.fail(
            409,
            'INVOICE_NOT_PAYABLE',
            'Invoice is not eligible for a full VNPay payment',
          );
        if (await this.activeVnpayAttempt(tx, invoiceId))
          this.fail(
            409,
            'PAYMENT_ATTEMPT_IN_PROGRESS',
            'A VNPay attempt is already in progress for this invoice',
          );
        const paymentUrl = this.vnpay.createPaymentUrl({
          txnRef,
          invoiceNumber: invoice.invoiceNumber,
          amountMinor: invoice.balanceMinor,
          clientIp,
          createdAt: now,
          expiresAt,
        });
        const result = {
          paymentAttemptId: attemptId,
          txnRef,
          status: 'PENDING',
          amountMinor: invoice.balanceMinor.toString(),
          currency: invoice.currency.trim(),
          paymentUrl,
          expiresAt: expiresAt.toISOString(),
          returnPath,
        };
        await tx.paymentAttempt.create({
          data: {
            id: attemptId,
            invoiceId,
            txnRef,
            amountMinor: invoice.balanceMinor,
            currency: invoice.currency,
            status: PaymentAttemptStatus.PENDING,
            returnPath,
            createdBy: auth.userId,
            expiresAt,
            createdAt: now,
          },
        });
        await tx.billingAuditLog.create({
          data: {
            eventType: 'billing.vnpay_attempt_created.v1',
            actorId: auth.userId,
            invoiceId,
          },
        });
        await tx.billingIdempotencyRecord.create({
          data: {
            scope,
            key: idem,
            requestHash,
            resourceId: attemptId,
            responseStatus: 201,
            responseBody: result as any,
          },
        });
        return result;
      });
    } catch (error) {
      if (
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002'
      ) {
        const raced = await this.replay(scope, idem, requestHash);
        if (raced) return raced;
      }
      throw error;
    }
  }
  async decideTransfer(
    paymentId: string,
    verify: boolean,
    dto: VerifyPaymentDto | ReasonInvoiceVersionDto,
    auth: PublicAuthContext,
    key?: string,
  ) {
    this.staff(auth);
    return this.db.$transaction(async (tx) => {
      const initial = await tx.payment.findUnique({
        where: { id: paymentId },
        select: { invoiceId: true },
      });
      if (!initial) this.fail(404, 'PAYMENT_NOT_FOUND', 'Not found');
      await this.lockInvoiceRow(tx, initial.invoiceId);
      const p = await tx.payment.findUnique({
        where: { id: paymentId },
        include: { invoice: true },
      });
      if (
        !p ||
        p.method !== PaymentMethod.MANUAL_BANK_TRANSFER ||
        p.status !== PaymentStatus.RECORDED ||
        p.invoice.version !== dto.expectedInvoiceVersion ||
        p.invoice.status !== InvoiceStatus.PAYMENT_PENDING_VERIFICATION
      )
        this.fail(409, 'INVALID_STATE_TRANSITION', 'Invalid state');
      const updated = await tx.payment.updateMany({
        where: { id: paymentId, status: PaymentStatus.RECORDED },
        data: {
          status: verify ? PaymentStatus.VERIFIED : PaymentStatus.REJECTED,
          verifiedAt: verify ? new Date() : null,
          claimedByAccountId: null,
          claimExpiresAt: null,
          version: { increment: 1 },
        },
      });
      if (!updated.count)
        this.fail(409, 'INVALID_STATE_TRANSITION', 'Giao dịch đã được xử lý.');
      const x = await tx.invoice.update({
        where: { id: p.invoiceId },
        data: {
          status: verify ? InvoiceStatus.PAID : InvoiceStatus.OUTSTANDING,
          paidMinor: verify ? p.invoice.totalMinor : 0n,
          balanceMinor: verify ? 0n : p.invoice.totalMinor,
          paidAt: verify ? new Date() : null,
          version: { increment: 1 },
        },
        include: { lines: true, payment: true, credits: true },
      });
      await this.auditOutbox(
        tx,
        x,
        verify ? 'billing.payment_recorded.v1' : 'billing.payment_rejected.v1',
        auth.userId,
      );
      return presentInvoice(x);
    });
  }
  async approveCredit(
    invoiceId: string,
    dto: CreditDto,
    auth: PublicAuthContext,
    key?: string,
  ) {
    if (auth.role !== 'ADMIN') this.fail(403, 'FORBIDDEN', 'Admin only');
    return this.db.$transaction(async (tx) => {
      await this.lockInvoiceRow(tx, invoiceId);
      if (await this.activeVnpayAttempt(tx, invoiceId))
        this.fail(
          409,
          'PAYMENT_ATTEMPT_IN_PROGRESS',
          'A VNPay attempt is already in progress for this invoice',
        );
      const x = await tx.invoice.findUnique({ where: { id: invoiceId } });
      if (!x) this.fail(404, 'INVOICE_NOT_FOUND', 'Not found');
      if (
        x.version !== dto.expectedInvoiceVersion ||
        x.status !== InvoiceStatus.OPEN
      )
        this.fail(409, 'VERSION_CONFLICT', 'Invalid invoice');
      const credit = await tx.creditApproval.create({
        data: {
          invoiceId,
          reasonCode: dto.reasonCode,
          reasonText: dto.reasonText,
          approvedBy: auth.userId,
        },
      });
      const invoice = await tx.invoice.update({
        where: { id: invoiceId },
        data: {
          status: InvoiceStatus.CREDIT_APPROVED,
          version: { increment: 1 },
        },
        include: { lines: true, payment: true, credits: true },
      });
      await this.auditOutbox(
        tx,
        invoice,
        'billing.credit_approved.v1',
        auth.userId,
      );
      return { invoice: presentInvoice(invoice), creditApproval: credit };
    });
  }
  async revokeCredit(
    invoiceId: string,
    creditId: string,
    dto: RevokeCreditDto,
    auth: PublicAuthContext,
    key?: string,
  ) {
    if (auth.role !== 'ADMIN') this.fail(403, 'FORBIDDEN', 'Admin only');
    return this.db.$transaction(async (tx) => {
      const c = await tx.creditApproval.findFirst({
        where: {
          id: creditId,
          invoiceId,
          status: CreditApprovalStatus.APPROVED,
        },
      });
      if (!c || c.version !== dto.expectedCreditVersion)
        this.fail(409, 'VERSION_CONFLICT', 'Invalid credit');
      await tx.creditApproval.update({
        where: { id: creditId },
        data: {
          status: CreditApprovalStatus.REVOKED,
          revokedAt: new Date(),
          version: { increment: 1 },
        },
      });
      const invoice = await tx.invoice.update({
        where: { id: invoiceId, version: dto.expectedInvoiceVersion },
        data: { status: InvoiceStatus.OUTSTANDING, version: { increment: 1 } },
        include: { lines: true, payment: true, credits: true },
      });
      await this.auditOutbox(
        tx,
        invoice,
        'billing.credit_revoked.v1',
        auth.userId,
      );
      return presentInvoice(invoice);
    });
  }
  async cancel(
    invoiceId: string,
    dto: CancelInvoiceDto,
    auth: PublicAuthContext,
    key?: string,
  ) {
    if (auth.role !== 'ADMIN') this.fail(403, 'FORBIDDEN', 'Admin only');
    return this.db.$transaction(async (tx) => {
      await this.lockInvoiceRow(tx, invoiceId);
      if (await this.activeVnpayAttempt(tx, invoiceId))
        this.fail(
          409,
          'PAYMENT_ATTEMPT_IN_PROGRESS',
          'A VNPay attempt is already in progress for this invoice',
        );
      const x = await tx.invoice.findUnique({ where: { id: invoiceId } });
      if (!x) this.fail(404, 'INVOICE_NOT_FOUND', 'Not found');
      if (x.status === InvoiceStatus.PAID || x.version !== dto.expectedVersion)
        this.fail(409, 'INVALID_STATE_TRANSITION', 'Paid invoice immutable');
      return presentInvoice(
        await tx.invoice.update({
          where: { id: invoiceId },
          data: { status: InvoiceStatus.CANCELLED, version: { increment: 1 } },
          include: { lines: true, payment: true, credits: true },
        }),
      );
    });
  }
  async condition(invoiceId: string, appointmentId: string) {
    const x = await this.db.invoice.findFirst({
      where: { id: invoiceId, appointmentId, type: InvoiceType.BASE },
    });
    if (!x) this.fail(404, 'INVOICE_NOT_FOUND', 'Not found');
    const condition =
      x.status === InvoiceStatus.PAID
        ? 'ADMISSION_PAYMENT_CONDITION_PAID'
        : x.status === InvoiceStatus.CREDIT_APPROVED
          ? 'ADMISSION_PAYMENT_CONDITION_APPROVED_CREDIT'
          : 'ADMISSION_PAYMENT_CONDITION_NOT_SATISFIED';
    return {
      invoiceId: x.id,
      appointmentId,
      condition,
      invoiceStatus: 'INVOICE_STATUS_' + x.status,
      balance: {
        amountMinor: String(x.balanceMinor),
        currencyCode: x.currency,
      },
      invoiceVersion: String(x.version),
    };
  }
  async addPerformed(input: any, key?: string) {
    if (
      input.serviceState !== 'CLINICAL_SERVICE_STATE_PERFORMED' &&
      input.serviceState !== 'PERFORMED'
    )
      this.fail(422, 'SERVICE_NOT_PERFORMED', 'Performed required');
    if (
      input.itemKind === 'CHARGE_ITEM_KIND_MEDICINE' ||
      input.itemKind === 'MEDICINE'
    )
      this.fail(422, 'MEDICINE_NOT_BILLABLE', 'Medicine not billable');
    let invoice = await this.db.invoice.findUnique({
      where: {
        appointmentId_type: {
          appointmentId: input.appointmentId,
          type: InvoiceType.SUPPLEMENTARY,
        },
      },
    });
    if (!invoice)
      invoice = await this.db.invoice.create({
        data: {
          invoiceNumber: this.number(),
          patientId: input.patientId,
          appointmentId: input.appointmentId,
          encounterId: input.encounterId,
          type: InvoiceType.SUPPLEMENTARY,
          status: InvoiceStatus.OPEN,
          sourceVersion: BigInt(input.medicalRecordVersion),
        },
      });
    const exists = await this.db.invoiceLine.findUnique({
      where: {
        source_sourceReferenceId: {
          source: LineSource.PERFORMED_SERVICE,
          sourceReferenceId: input.performedServiceId,
        },
      },
    });
    if (exists)
      return {
        invoice: await this.get(invoice.id),
        line: exists,
        created: false,
        idempotentReplay: true,
      };
    const qty = Number(input.quantity),
      unit = BigInt(input.unitAmount.amountMinor),
      lineAmount = unit * BigInt(qty);
    const line = await this.db.invoiceLine.create({
      data: {
        invoiceId: invoice.id,
        lineNo:
          (await this.db.invoiceLine.count({
            where: { invoiceId: invoice.id },
          })) + 1,
        source: LineSource.PERFORMED_SERVICE,
        sourceReferenceId: input.performedServiceId,
        serviceId: input.serviceId,
        descriptionSnapshot: input.descriptionSnapshot,
        quantity: qty,
        unitAmountMinor: unit,
        lineAmountMinor: lineAmount,
        priceReferenceId: input.priceReferenceId || null,
        performedAt: input.performedAt
          ? new Date(Number(input.performedAt.seconds) * 1000)
          : new Date(),
      },
    });
    await this.db.invoice.update({
      where: { id: invoice.id },
      data: {
        subtotalMinor: { increment: lineAmount },
        totalMinor: { increment: lineAmount },
        balanceMinor: { increment: lineAmount },
        version: { increment: 1 },
      },
    });
    return {
      invoice: await this.get(invoice.id),
      line,
      created: true,
      idempotentReplay: false,
    };
  }
  async addServiceOrderCharge(input: any, auth: PublicAuthContext) {
    if (auth.role === 'DOCTOR') await this.assertDoctorInvoice(auth, input);
    if (!['DOCTOR', 'RECEPTIONIST', 'ADMIN'].includes(auth.role))
      this.fail(403, 'FORBIDDEN', 'Doctor or staff only');
    const appointmentId = input.appointmentId,
      patientId = input.patientId,
      encounterId = input.encounterId,
      serviceId = input.serviceId,
      serviceName = input.serviceName || 'Dịch vụ cận lâm sàng',
      amountMinor = BigInt(input.amountMinor || 0),
      orderId = input.orderId || randomUUID();
    if (!appointmentId || !patientId || !serviceId)
      this.fail(
        400,
        'BAD_REQUEST',
        'appointmentId, patientId and serviceId are required',
      );
    return this.db.$transaction(async (tx) => {
      let invoice = await tx.invoice.findUnique({
        where: {
          appointmentId_type: {
            appointmentId,
            type: InvoiceType.SUPPLEMENTARY,
          },
        },
        include: { lines: true, payment: true, credits: true },
      });
      if (!invoice) {
        invoice = await tx.invoice.create({
          data: {
            invoiceNumber: this.number(),
            patientId,
            appointmentId,
            encounterId: encounterId || null,
            type: InvoiceType.SUPPLEMENTARY,
            status: InvoiceStatus.OPEN,
            currency: 'VND',
            subtotalMinor: 0n,
            totalMinor: 0n,
            paidMinor: 0n,
            balanceMinor: 0n,
            sourceVersion: 1n,
          },
          include: { lines: true, payment: true, credits: true },
        });
      }
      const exists = await tx.invoiceLine.findUnique({
        where: {
          source_sourceReferenceId: {
            source: LineSource.PERFORMED_SERVICE,
            sourceReferenceId: orderId,
          },
        },
      });
      if (exists)
        return {
          invoice: presentInvoice(invoice),
          line: exists,
          created: false,
        };
      const lineCount = await tx.invoiceLine.count({
        where: { invoiceId: invoice.id },
      });
      const line = await tx.invoiceLine.create({
        data: {
          invoiceId: invoice.id,
          lineNo: lineCount + 1,
          source: LineSource.PERFORMED_SERVICE,
          sourceReferenceId: orderId,
          serviceId,
          descriptionSnapshot: serviceName,
          quantity: 1,
          unitAmountMinor: amountMinor,
          lineAmountMinor: amountMinor,
          performedAt: new Date(),
        },
      });
      const updated = await tx.invoice.update({
        where: { id: invoice.id },
        data: {
          subtotalMinor: { increment: amountMinor },
          totalMinor: { increment: amountMinor },
          balanceMinor: { increment: amountMinor },
          version: { increment: 1 },
        },
        include: { lines: true, payment: true, credits: true },
      });
      await this.auditOutbox(
        tx,
        updated,
        'billing.supplementary_order_added.v1',
        auth.userId,
      );
      return { invoice: presentInvoice(updated), line, created: true };
    });
  }
  async removeServiceOrderCharge(orderId: string, auth: PublicAuthContext) {
    if (!['DOCTOR', 'RECEPTIONIST', 'ADMIN'].includes(auth.role))
      this.fail(403, 'FORBIDDEN', 'Doctor or staff only');
    return this.db.$transaction(async (tx) => {
      const line = await tx.invoiceLine.findUnique({
        where: {
          source_sourceReferenceId: {
            source: LineSource.PERFORMED_SERVICE,
            sourceReferenceId: orderId,
          },
        },
      });
      if (!line) return { success: true, removed: false };
      const invoice = await tx.invoice.findUnique({
        where: { id: line.invoiceId },
        include: { lines: true, payment: true, credits: true },
      });
      if (!invoice) return { success: true, removed: false };
      if (auth.role === 'DOCTOR') await this.assertDoctorInvoice(auth, invoice);
      if (invoice.status === InvoiceStatus.PAID || invoice.paidMinor > 0n) {
        this.fail(
          409,
          'INVOICE_ALREADY_PAID',
          'Cannot remove line from paid invoice',
        );
      }
      await tx.invoiceLine.delete({ where: { id: line.id } });
      const amount = line.lineAmountMinor;
      const newTotal =
        invoice.totalMinor > amount ? invoice.totalMinor - amount : 0n;
      const newSubtotal =
        invoice.subtotalMinor > amount ? invoice.subtotalMinor - amount : 0n;
      const newBalance =
        invoice.balanceMinor > amount ? invoice.balanceMinor - amount : 0n;
      const updated = await tx.invoice.update({
        where: { id: invoice.id },
        data: {
          subtotalMinor: newSubtotal,
          totalMinor: newTotal,
          balanceMinor: newBalance,
          version: { increment: 1 },
        },
        include: { lines: true, payment: true, credits: true },
      });
      return { success: true, removed: true, invoice: presentInvoice(updated) };
    });
  }
  async finalizeSupplementary(input: any) {
    const x = await this.db.invoice.findUnique({
      where: {
        appointmentId_type: {
          appointmentId: input.appointmentId,
          type: InvoiceType.SUPPLEMENTARY,
        },
      },
      include: { lines: true, payment: true, credits: true },
    });
    if (!x)
      return {
        invoice: null,
        outstandingBalance: { amountMinor: '0', currencyCode: 'VND' },
        clinicalCompletionAllowed: true,
        idempotentReplay: false,
      };
    const status = x.balanceMinor > 0 ? InvoiceStatus.OUTSTANDING : x.status;
    const updated = await this.db.invoice.update({
      where: { id: x.id },
      data: {
        status,
        dueAt: input.dueAt
          ? new Date(Number(input.dueAt.seconds) * 1000)
          : null,
        version: { increment: 1 },
      },
      include: { lines: true, payment: true, credits: true },
    });
    return {
      invoice: presentInvoice(updated),
      outstandingBalance: {
        amountMinor: String(updated.balanceMinor),
        currencyCode: 'VND',
      },
      clinicalCompletionAllowed: true,
      idempotentReplay: false,
    };
  }
  private async lockInvoiceRow(tx: any, invoiceId: string) {
    await tx.$queryRaw(
      Prisma.sql`SELECT "id" FROM "public"."invoices" WHERE "id" = ${invoiceId}::uuid FOR UPDATE`,
    );
  }
  private async activeVnpayAttempt(tx: any, invoiceId: string) {
    const now = new Date();
    await tx.paymentAttempt.updateMany({
      where: {
        invoiceId,
        status: PaymentAttemptStatus.PENDING,
        expiresAt: { lte: now },
      },
      data: { status: PaymentAttemptStatus.EXPIRED, completedAt: now },
    });
    return tx.paymentAttempt.findFirst({
      where: {
        invoiceId,
        status: PaymentAttemptStatus.PENDING,
        expiresAt: { gt: now },
      },
      select: { id: true },
    });
  }
  private safeReturnPath(value: string) {
    if (
      !value.startsWith('/') ||
      value.startsWith('//') ||
      value.includes('\\') ||
      /[\u0000-\u001f]/.test(value)
    )
      this.fail(
        422,
        'INVALID_RETURN_PATH',
        'Return path must be an internal application path',
      );
    try {
      const parsed = new URL(value, 'https://maternal.invalid');
      if (parsed.origin !== 'https://maternal.invalid')
        this.fail(
          422,
          'INVALID_RETURN_PATH',
          'Return path must be an internal application path',
        );
      return parsed.pathname + parsed.search + parsed.hash;
    } catch (error) {
      if (error instanceof BillingDomainException) throw error;
      this.fail(422, 'INVALID_RETURN_PATH', 'Return path is invalid');
    }
  }
  private async patientId(auth: PublicAuthContext) {
    if (!this.access)
      this.fail(
        503,
        'BILLING_ACCESS_UNAVAILABLE',
        'Cannot verify invoice access',
      );
    return this.access!.patientId(auth);
  }
  private async assertDoctorInvoice(auth: PublicAuthContext, invoice: any) {
    if (!this.access)
      this.fail(
        503,
        'BILLING_ACCESS_UNAVAILABLE',
        'Cannot verify invoice access',
      );
    return this.access!.assertDoctorInvoice(auth, invoice);
  }
  private staff(a: PublicAuthContext) {
    if (!STAFF.includes(a.role)) this.fail(403, 'FORBIDDEN', 'Staff only');
  }
  private key(k?: string) {
    if (!k) this.fail(400, 'IDEMPOTENCY_KEY_REQUIRED', 'Key required');
    return k;
  }
  private hash(x: any) {
    return createHash('sha256').update(JSON.stringify(x)).digest('hex');
  }
  private async replay(scope: string, key: string, hash: string) {
    const x = await this.db.billingIdempotencyRecord.findUnique({
      where: { scope_key: { scope, key } },
    });
    if (!x) return null;
    if (x.requestHash !== hash)
      this.fail(409, 'IDEMPOTENCY_KEY_REUSED', 'Key reused');
    return x.responseBody;
  }
  private number() {
    return (
      'INV' +
      Date.now().toString(36).toUpperCase() +
      randomUUID().replace(/-/g, '').slice(0, 6).toUpperCase()
    );
  }
  private async auditOutbox(tx: any, x: any, event: string, actorId?: string) {
    await tx.billingAuditLog.create({
      data: { eventType: event, actorId: actorId || null, invoiceId: x.id },
    });
    await tx.billingOutboxEvent.create({
      data: {
        eventType: event,
        aggregateId: x.id,
        aggregateVersion: x.version,
        payload: {
          eventVersion: 1,
          aggregateType: 'invoice',
          aggregateId: x.id,
          data: {
            invoiceId: x.id,
            appointmentId: x.appointmentId,
            patientId: x.patientId,
            status: x.status,
            ...(event === 'billing.payment_recorded.v1'
              ? { amountMinor: x.paidMinor.toString(), currency: x.currency }
              : {}),
          },
        },
      },
    });
  }
  private fail(s: number, c: string, m: string): never {
    throw new BillingDomainException(c, m, s);
  }
}
