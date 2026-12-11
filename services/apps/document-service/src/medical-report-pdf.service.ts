import { Injectable } from '@nestjs/common';
import type { Content, ContentText, TableCell, TDocumentDefinitions } from 'pdfmake/interfaces';
import { createRequire } from 'node:module';
import * as path from 'path';
import * as fs from 'fs';

// eslint-disable-next-line @typescript-eslint/no-var-requires
const pdfmake = require('pdfmake');

export interface MedicalReportData {
  appointmentCode: string;
  encounterId: string;
  patientId: string;
  roomCode?: string;
  roomName?: string;
  examinationDate: string;
  examinationTime?: string;

  // Patient
  patientName: string;
  patientDob?: string;
  patientAge?: number | string;
  patientPhone?: string;
  patientNationalId?: string;
  patientAddress?: string;
  emergencyContact?: string;
  pregnancyWeek?: string;

  // Vitals
  vitals?: {
    bloodPressure?: string;
    heartRate?: string;
    temperature?: string;
    weight?: string;
    height?: string;
    bmi?: string;
  };

  // Clinical
  chiefComplaint?: string;
  clinicalExamination?: string;
  primaryDiagnosis: string;
  doctorNotes?: string;

  // Paraclinical orders
  clinicalOrders?: Array<{
    name: string;
    category?: string;
    result?: string;
    status?: string;
  }>;

  // Prescriptions
  prescriptions?: Array<{
    name: string;
    strength?: string;
    quantity: number | string;
    unit?: string;
    dosage?: string;
    frequency?: string;
    instruction?: string;
  }>;

  // Care Advice & Treatment Plan
  careAdvice?: Array<{
    category?: string;
    title: string;
    description: string;
  }>;

  // Follow-up
  followUpDate?: string;
  followUpRelative?: string;

  // Doctor
  doctorName: string;
  finalizedAt?: string;
}

// The service image packages the same symbol used by PortalBrand in the frontend.
const logoPath = path.join(process.cwd(), 'assets', 'brand', 'logo-symbol-ui.png');

const orderStatuses: Record<string, string> = {
  ORDERED: 'Đã chỉ định',
  IN_PROGRESS: 'Đang thực hiện',
  PERFORMED: 'Chờ kết quả',
  RESULT_AVAILABLE: 'Đã có kết quả',
  VERIFIED: 'Đã có kết quả',
  COMPLETED: 'Đã có kết quả',
  CANCELLED: 'Đã hủy',
};

function formatBirthDate(value?: string) {
  const date = value?.trim();
  if (!date) return '—';

  // Keep the recorded calendar date, including for ISO timestamps.
  const isoDate = /^(\d{4})-(\d{2})-(\d{2})(?:$|T)/.exec(date);
  if (isoDate) return `${isoDate[3]}/${isoDate[2]}/${isoDate[1]}`;

  const localDate = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(date);
  return localDate
    ? `${localDate[1].padStart(2, '0')}/${localDate[2].padStart(2, '0')}/${localDate[3]}`
    : '—';
}

function formatPhone(value?: string) {
  return value?.trim().replace(/^(?:\+84|0084)[\s.-]*([1-9](?:[\s.-]*\d){8,9})$/, '0$1') || '—';
}

function section(text: string): ContentText {
  return { text, font: 'BeVietnamPro', bold: true, fontSize: 10.5, margin: [0, 8, 0, 4], headlineLevel: 1 };
}

const printTableLayout = {
  hLineWidth: () => 0.35,
  vLineWidth: () => 0.35,
  paddingLeft: () => 5,
  paddingRight: () => 5,
  paddingTop: () => 3,
  paddingBottom: () => 3,
};

@Injectable()
export class MedicalReportPdfService {
  private isFontConfigured = false;

  private configureFonts() {
    if (this.isFontConfigured) return;

    const runtimeRequire = createRequire(path.join(process.cwd(), 'package.json'));
    const fontDir = path.dirname(runtimeRequire.resolve('pdfmake/fonts/Roboto/Roboto-Regular.ttf'));
    const brandFontDir = path.join(process.cwd(), 'assets', 'fonts');

    pdfmake.setFonts({
      Roboto: {
        normal: path.join(fontDir, 'Roboto-Regular.ttf'),
        bold: path.join(fontDir, 'Roboto-Medium.ttf'),
        italics: path.join(fontDir, 'Roboto-Italic.ttf'),
        bolditalics: path.join(fontDir, 'Roboto-MediumItalic.ttf'),
      },
      BeVietnamPro: {
        normal: path.join(brandFontDir, 'BeVietnamPro-Regular.ttf'),
        bold: path.join(brandFontDir, 'BeVietnamPro-Bold.ttf'),
        italics: path.join(brandFontDir, 'BeVietnamPro-Regular.ttf'),
        bolditalics: path.join(brandFontDir, 'BeVietnamPro-Bold.ttf'),
      },
    });

    this.isFontConfigured = true;
  }

  async generateReportPdf(data: MedicalReportData): Promise<Buffer> {
    this.configureFonts();

    const logo = await fs.promises.readFile(logoPath);
    const patientName = data.patientName.toUpperCase();
    const vitals = data.vitals ?? {};
    const vitalsHeadings = ['Huyết áp', 'Mạch / Nhịp tim', 'Nhiệt độ', 'Chiều cao', 'Cân nặng', 'Chỉ số BMI'];
    const vitalsValues = [
      vitals.bloodPressure,
      vitals.heartRate,
      vitals.temperature,
      vitals.height && (String(vitals.height).includes('cm') ? String(vitals.height) : `${vitals.height} cm`),
      vitals.weight && (String(vitals.weight).includes('kg') ? String(vitals.weight) : `${vitals.weight} kg`),
      vitals.bmi,
    ];

    const orders = data.clinicalOrders ?? [];
    const medications = data.prescriptions ?? [];
    const advice = data.careAdvice ?? [];

    const docDefinition: TDocumentDefinitions = {
      pageSize: 'A4',
      pageMargins: [35, 30, 35, 38],
      defaultStyle: { font: 'Roboto', fontSize: 9.5, color: '#000000', lineHeight: 1.18 },
      images: { hospitalLogo: `data:image/png;base64,${logo.toString('base64')}` },
      pageBreakBefore: (currentNode, nodeContainer) =>
        currentNode.headlineLevel === 1 && nodeContainer.getFollowingNodesOnPage().length === 0,
      content: [
        {
          columnGap: 14,
          columns: [
            {
              width: '*',
              stack: [
                {
                  columnGap: 8,
                  columns: [
                    { image: 'hospitalLogo', width: 37 },
                    {
                      font: 'BeVietnamPro',
                      bold: true,
                      margin: [0, 1, 0, 0],
                      stack: [
                        {
                          text: [
                            { text: 'TÂM AN', fontSize: 19, color: '#0b4f9c' },
                            { text: '  HOSPITAL', fontSize: 9, characterSpacing: 0.7, color: '#e67e22' },
                          ],
                        },
                        {
                          text: [
                            'Trọn vẹn yêu thương, vẹn toàn ',
                            { text: 'yên tâm', color: '#e67e22', bold: true },
                          ],
                          fontSize: 8.5,
                          color: '#475569',
                        },
                      ],
                    },
                  ],
                },
                { text: 'Địa chỉ: Tòa nhà Bệnh viện Phụ sản Tâm An,\n45 Phố Yersin, Hai Bà Trưng, Hà Nội', margin: [0, 4, 0, 1] },
                { text: [{ text: 'Hotline: ', bold: true }, '024 3999 8888'] },
              ],
            },
            {
              width: 216,
              alignment: 'right',
              stack: [
                { text: `MÃ PHIẾU: ${data.appointmentCode}`, bold: true },
                { text: `Ngày khám: ${data.examinationDate}${data.examinationTime ? ` (${data.examinationTime})` : ''}` },
                { text: `Phòng tiếp nhận: ${[data.roomCode, data.roomName].filter(Boolean).join('\n') || '—'}` },
              ],
            },
          ],
        },
        {
          canvas: [{ type: 'line', x1: 0, y1: 0, x2: 525, y2: 0, lineWidth: 0.75, lineColor: '#000000' }],
          margin: [0, 7, 0, 9],
        },
        {
          text: 'PHIẾU KẾT QUẢ KHÁM BỆNH',
          fontSize: 15,
          bold: true,
          alignment: 'center',
          margin: [0, 0, 0, 3],
        },

        section('I. THÔNG TIN HÀNH CHÍNH BỆNH NHÂN'),
        {
          columnGap: 12,
          columns: [
            [
              { text: [{ text: 'Họ và tên: ', bold: true }, patientName] },
              { text: [{ text: 'Số điện thoại: ', bold: true }, formatPhone(data.patientPhone)] },
              { text: [{ text: 'Địa chỉ: ', bold: true }, data.patientAddress || '—'] },
              ...(data.pregnancyWeek ? [{ text: [{ text: 'Tuần thai kỳ: ', bold: true }, data.pregnancyWeek] }] : []),
            ],
            [
              { text: [
                { text: 'Ngày sinh: ', bold: true },
                formatBirthDate(data.patientDob),
              ] },
              { text: [{ text: 'CCCD / Định danh: ', bold: true }, data.patientNationalId || '—'] },
              { text: [{ text: 'Bác sĩ phụ trách: ', bold: true }, data.doctorName] },
            ],
          ],
        },

        section('II. TIẾP NHẬN VÀ CHỈ SỐ SỨC KHỎE'),
        ...(data.chiefComplaint ? [{
          text: [{ text: 'Lý do khám / Triệu chứng ban đầu: ', bold: true }, data.chiefComplaint],
          margin: [0, 0, 0, 4] as [number, number, number, number],
        }] : []),
        {
          table: {
            headerRows: 1,
            widths: ['*', '*', '*', '*', '*', '*'],
            body: [
              vitalsHeadings.map((text) => ({ text, bold: true, alignment: 'center' })),
              vitalsValues.map((value) => ({ text: value || '—', alignment: 'center' })),
            ],
          },
          layout: printTableLayout,
        },

        section('III. CHỈ ĐỊNH CẬN LÂM SÀNG'),
        orders.length ? {
          table: {
            headerRows: 1,
            widths: [25, '*', 104, 91],
            body: [
              [
                { text: 'STT', bold: true, alignment: 'center' },
                { text: 'Tên dịch vụ cận lâm sàng', bold: true },
                { text: 'Phân loại', bold: true },
                { text: 'Trạng thái', bold: true },
              ],
              ...orders.map((order, index): TableCell[] => [
                { text: String(index + 1).padStart(2, '0'), alignment: 'center' },
                order.name,
                order.category || 'Cận lâm sàng',
                orderStatuses[order.status ?? ''] || order.status || 'Đã chỉ định',
              ]),
            ],
          },
          layout: printTableLayout,
        } : { text: 'Không có chỉ định cận lâm sàng trong lượt khám này.' },

        section('IV. CHẨN ĐOÁN VÀ KẾT LUẬN'),
        ...(data.clinicalExamination ? [{
          text: [{ text: 'Diễn biến khám lâm sàng: ', bold: true }, data.clinicalExamination],
        }] : []),
        { text: [{ text: 'Chẩn đoán xác định: ', bold: true }, data.primaryDiagnosis || '—'] },

        section('V. ĐƠN THUỐC ĐIỀU TRỊ'),
        medications.length ? {
          table: {
            headerRows: 1,
            widths: [25, 165, '*'],
            body: [
              [
                { text: 'STT', bold: true, alignment: 'center' },
                { text: 'Tên thuốc và hàm lượng', bold: true },
                { text: 'Liều dùng và hướng dẫn sử dụng', bold: true },
              ],
              ...medications.map((medication, index): TableCell[] => [
                { text: String(index + 1).padStart(2, '0'), alignment: 'center' },
                {
                  stack: [
                    { text: medication.name, bold: true },
                    ...(medication.strength ? [{ text: medication.strength, fontSize: 8.5 }] : []),
                  ],
                },
                {
                  stack: [
                    { text: [medication.dosage, medication.frequency].filter(Boolean).join(' · ') || '—', bold: true },
                    ...(medication.instruction ? [{ text: medication.instruction }] : []),
                  ],
                },
              ]),
            ],
          },
          layout: printTableLayout,
        } : { text: 'Không kê đơn thuốc trong lượt khám này.' },

        section('VI. KẾ HOẠCH THEO DÕI VÀ DẶN DÒ CHĂM SÓC THAI KỲ'),
        ...(advice.length ? advice.map((item): Content => ({
          stack: [
            {
              text: [
                ...(item.category && !['Chăm sóc thai kỳ', '[Chăm sóc thai kỳ]'].includes(item.category)
                  ? [`[${item.category}] `] : []),
                item.title,
              ],
              bold: true,
            },
            { text: item.description },
          ],
          margin: [0, 0, 0, 4],
        })) : [{ text: 'Chưa ghi nhận dặn dò.' }]),

        {
          stack: [
            {
              text: [
                { text: 'LỊCH HẸN TÁI KHÁM ĐỊNH KỲ: ', bold: true, fontSize: 10.5 },
                data.followUpDate
                  ? `${data.followUpDate}${data.followUpRelative ? ` (${data.followUpRelative})` : ''}`
                  : 'Theo lịch hẹn tiếp theo của bác sĩ hoặc khi có dấu hiệu bất thường',
              ],
              bold: true,
              fontSize: 10.5,
            },
            {
              text: 'Lưu ý: Bệnh nhân vui lòng mang theo Phiếu kết quả này và sổ theo dõi thai kỳ khi đến tái khám.',
              fontSize: 8.5,
              margin: [0, 2, 0, 0],
            },
          ],
          margin: [0, 5, 0, 12],
        },

        {
          unbreakable: true,
          stack: [
            {
              columns: [
                { text: '' },
                { text: `Hà Nội, ngày ${data.examinationDate}`, italics: true, alignment: 'center' },
              ],
              margin: [0, 0, 0, 2],
            },
            {
              columns: [
                {
                  alignment: 'center',
                  stack: [
                    { text: 'THAI PHỤ', bold: true },
                    { text: '(Ký và ghi rõ họ tên)', fontSize: 8.5, italics: true },
                    { text: patientName, bold: true, margin: [0, 33, 0, 0] },
                  ],
                },
                {
                  alignment: 'center',
                  stack: [
                    { text: 'BÁC SĨ KHÁM BỆNH', bold: true },
                    { text: '(Ký, đóng dấu và ghi rõ họ tên)', fontSize: 8.5, italics: true },
                    { text: data.doctorName, bold: true, margin: [0, 33, 0, 0] },
                  ],
                },
              ],
            },
          ],
        },
      ],

      footer: (page, total) => ({
        columns: [
          { text: 'Hệ thống Bệnh án Điện tử (EMR) — Bệnh viện Phụ sản Tâm An' },
          { text: `Trang ${page} / ${total}`, alignment: 'right' },
        ],
        fontSize: 8,
        margin: [35, 10, 35, 0],
      }),
    };

    return pdfmake.createPdf(docDefinition).getBuffer();
  }
}
