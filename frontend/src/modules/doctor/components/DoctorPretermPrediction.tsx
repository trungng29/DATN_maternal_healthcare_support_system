import { useEffect, useRef, useState } from 'react';
import { Alert, Button, Checkbox, Form, Skeleton, Tag } from 'antd';
import {
  ExperimentOutlined,
  FileDoneOutlined,
  ReloadOutlined,
} from '@ant-design/icons';
import type { Requester } from '../../../services/catalog';
import {
  getPredictionModel,
  predictPreterm,
  type PredictionModel,
  type PretermPrediction,
} from '../../../services/prediction';
import '../../../styles/doctor-prediction.css';
import { PredictionFieldInput } from './PredictionFieldInput';
import { predictionFieldError } from './predictionInputs';
import { PredictionAssessment } from './PredictionAssessment';

type Entry = { value: number | null; unknown: boolean };

export interface PredictionDemoSample {
  label: string;
  description: string;
  modelSha256: string;
  features: Record<string, number | null>;
}

// Keep a fast response from flashing through the loading transition. This is
// indeterminate presentation time, not simulated progress or extra model work.
function assessmentTransition(signal: AbortSignal) {
  return new Promise<void>((resolve) => {
    if (
      signal.aborted ||
      window.matchMedia('(prefers-reduced-motion: reduce)').matches
    )
      return resolve();
    const finish = () => {
      window.clearTimeout(timer);
      signal.removeEventListener('abort', finish);
      resolve();
    };
    const timer = window.setTimeout(finish, 600);
    signal.addEventListener('abort', finish, { once: true });
  });
}

export function DoctorPretermPrediction({
  request,
  demoSamples,
  initialValues,
  runPrediction,
}: {
  request: Requester;
  demoSamples?: PredictionDemoSample[];
  initialValues?: Record<string, number | null>;
  runPrediction?: (modelSha256: string, features: Record<string, number | null>, signal: AbortSignal) => Promise<PretermPrediction>;
}) {
  const [model, setModel] = useState<PredictionModel | null>(null);
  const [entries, setEntries] = useState<Record<string, Entry>>({});
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [submitted, setSubmitted] = useState(false);
  const [result, setResult] = useState<PretermPrediction | null>(null);
  const [reload, setReload] = useState(0);
  const [formCollapsed, setFormCollapsed] = useState(false);
  const revision = useRef(0);
  const inFlight = useRef<AbortController | null>(null);
  const formRef = useRef<HTMLDivElement>(null);
  const assessmentRef = useRef<HTMLElement>(null);

  useEffect(() => {
    if (!busy && !result) return;
    const reduced = window.matchMedia(
      '(prefers-reduced-motion: reduce)',
    ).matches;
    const timer = window.setTimeout(
      () => {
        const stage = assessmentRef.current;
        // Reports can be several screens long; bring the score itself into view.
        const target = result && !busy
          ? stage?.querySelector<HTMLElement>('.preterm-score-visual') ?? stage
          : stage;
        target?.scrollIntoView?.({
          behavior: reduced ? 'auto' : 'smooth',
          block: 'center',
        });
      },
      busy && !reduced ? 420 : 0,
    );
    return () => window.clearTimeout(timer);
  }, [busy, result]);

  useEffect(() => {
    let active = true;
    setLoading(true);
    setBusy(false);
    setError('');
    setModel(null);
    setResult(null);
    setFormCollapsed(false);
    getPredictionModel(request)
      .then((data) => {
        if (!active) return;
        setModel(data);
        setEntries(
          Object.fromEntries(
            data.features.map((field) => [
              field.key,
              { value: initialValues?.[field.key] ?? null, unknown: initialValues ? initialValues[field.key] === null : false },
            ]),
          ),
        );
        setSubmitted(false);
      })
      .catch((reason) => {
        if (active)
          setError(
            reason instanceof Error
              ? reason.message
              : 'Không thể tải thông tin mô hình.',
          );
      })
      .finally(() => {
        if (active) setLoading(false);
      });
    return () => {
      active = false;
      revision.current += 1;
      inFlight.current?.abort();
    };
  }, [request, reload]);

  const update = (key: string, change: Partial<Entry>) => {
    revision.current += 1;
    inFlight.current?.abort();
    setBusy(false);
    setEntries((current) => ({
      ...current,
      [key]: { ...current[key], ...change },
    }));
    setResult(null);
    setFormCollapsed(false);
    setError('');
  };

  const completed =
    model?.features.filter((field) => {
      const entry = entries[field.key];
      return (
        entry &&
        (entry.unknown ||
          (entry.value !== null && !predictionFieldError(field, entry.value)))
      );
    }).length ?? 0;
  const known = Object.values(entries).filter(
    (entry) => !entry.unknown && entry.value !== null,
  ).length;

  const submit = async () => {
    if (!model?.ready || busy) return;
    setSubmitted(true);
    setResult(null);
    if (completed !== model.features.length || !known) return;
    const values = Object.fromEntries(
      model.features.map((field) => [
        field.key,
        entries[field.key].unknown ? null : entries[field.key].value,
      ]),
    );
    const currentRevision = ++revision.current;
    const controller = new AbortController();
    inFlight.current = controller;
    setBusy(true);
    setFormCollapsed(true);
    setError('');
    try {
      const [prediction] = await Promise.all([
        runPrediction ? runPrediction(model.modelSha256, values, controller.signal) : predictPreterm(request, model.modelSha256, values, controller.signal),
        assessmentTransition(controller.signal),
      ]);
      if (revision.current === currentRevision) setResult(prediction);
    } catch (reason) {
      if (revision.current === currentRevision && !controller.signal.aborted) {
        setError(
          reason instanceof Error ? reason.message : 'Không thể tính dự đoán.',
        );
        setFormCollapsed(false);
        formRef.current?.scrollIntoView?.({
          behavior: 'smooth',
          block: 'start',
        });
      }
    } finally {
      controller.abort();
      if (revision.current === currentRevision) setBusy(false);
    }
  };

  const reset = () => {
    revision.current += 1;
    inFlight.current?.abort();
    setBusy(false);
    setResult(null);
    setFormCollapsed(false);
    setError('');
    setSubmitted(false);
    setEntries(
      Object.fromEntries(
        (model?.features ?? []).map((field) => [
          field.key,
          { value: null, unknown: false },
        ]),
      ),
    );
  };

  const groups = [...new Set(model?.features.map((field) => field.group))];

  const editInputs = () => {
    revision.current += 1;
    inFlight.current?.abort();
    setBusy(false);
    setResult(null);
    setError('');
    setFormCollapsed(false);
    window.requestAnimationFrame(() =>
      formRef.current?.scrollIntoView?.({
        behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches
          ? 'auto'
          : 'smooth',
        block: 'start',
      }),
    );
  };

  const loadSample = (sample: PredictionDemoSample) => {
    if (!model || busy) return;
    reset();
    if (
      sample.modelSha256 !== model.modelSha256 ||
      model.features.some((field) => !(field.key in sample.features))
    ) {
      setError('Ca mẫu không khớp phiên bản mô hình hiện tại.');
      return;
    }
    setEntries(
      Object.fromEntries(
        model.features.map((field) => [
          field.key,
          {
            value: sample.features[field.key],
            unknown: sample.features[field.key] === null,
          },
        ]),
      ),
    );
  };

  return (
    <section className="preterm-workspace" aria-label="Dự đoán sinh non">
      <header className="preterm-heading">
        <div>
          <h1>Dự đoán sinh non</h1>
          <p>Nhập thông tin thai phụ để đánh giá bằng mô hình MAII-v1.</p>
        </div>
        <div className="preterm-heading-actions">
          {demoSamples?.map((sample) => (
            <Button
              key={sample.label}
              title={sample.description}
              disabled={!model?.ready || busy}
              onClick={() => loadSample(sample)}
            >
              {sample.label}
            </Button>
          ))}
          <Button
            icon={<ReloadOutlined />}
            onClick={() => {
              reset();
              setReload((n) => n + 1);
            }}
            disabled={loading || busy}
          >
            Tải lại mô hình
          </Button>
        </div>
      </header>

      {error && (
        <Alert
          type="error"
          showIcon
          title="Không thể xử lý yêu cầu"
          description={error}
          action={
            !model && !loading ? (
              <Button onClick={() => setReload((n) => n + 1)}>Thử lại</Button>
            ) : undefined
          }
        />
      )}
      {loading ? (
        <Skeleton active paragraph={{ rows: 8 }} />
      ) : (
        model && (
          <>
            {!model.ready && (
              <Alert
                type="warning"
                showIcon
                title="Mô hình chưa sẵn sàng để dự đoán"
                description={model.reason}
              />
            )}
            {!formCollapsed && (
              <Alert
                type="info"
                showIcon
                title="Cách đọc kết quả"
                description={model.note}
              />
            )}
            <div
              className={`preterm-layout${formCollapsed ? ' is-assessing' : ''}`}
            >
              {formCollapsed && (
                <div className="preterm-input-summary">
                  <span className="preterm-summary-icon">
                    <FileDoneOutlined />
                  </span>
                  <div>
                    <strong>Thông tin đầu vào đã ghi nhận</strong>
                    <p>
                      {known} biến đã biết · {model.features.length - known}{' '}
                      biến chưa biết
                    </p>
                  </div>
                  <Button
                    disabled={busy}
                    onClick={editInputs}
                    aria-expanded={false}
                  >
                    Xem / chỉnh sửa
                  </Button>
                </div>
              )}
              <div
                ref={formRef}
                className={`preterm-form-collapse${formCollapsed ? ' is-collapsed' : ''}`}
                aria-hidden={formCollapsed}
                inert={formCollapsed}
              >
                <div className="preterm-form-collapse-inner">
                  <Form
                    className="preterm-form"
                    layout="vertical"
                    onFinish={() => void submit()}
                  >
                    <div className="preterm-form-intro">
                      <h2>Thông tin đầu vào</h2>
                      <Tag>
                        {completed}/{model.features.length} biến đã khai báo
                      </Tag>
                      <p>
                        Hỏi theo câu gợi ý dưới từng trường. Chọn câu trả lời
                        theo tên; các ô số có đơn vị và nút − / +. Mỗi nhóm
                        checkbox chỉ chọn một câu trả lời; bấm lại để bỏ chọn.
                        Chọn “Chưa biết” khi thiếu thông tin, không dùng 0 thay
                        cho dữ liệu chưa có.
                      </p>
                      <details className="preterm-interview-guide">
                        <summary>Hướng dẫn hỏi bệnh và nhập dữ liệu</summary>
                        <ol>
                          <li>
                            Đối chiếu cùng một hồ sơ và thời điểm ghi nhận; phân
                            biệt bệnh có trước thai kỳ với bệnh xuất hiện trong
                            thai kỳ.
                          </li>
                          <li>
                            Đọc câu hỏi gợi ý cho bệnh nhân, mở “Cách nhập” để
                            xem đơn vị, ví dụ và trường hợp đặc biệt.
                          </li>
                          <li>
                            “Không” là câu trả lời đã xác nhận; “Chưa biết” là
                            thiếu thông tin. Với số lần, 0 có nghĩa là chưa từng
                            xảy ra.
                          </li>
                          <li>
                            Trường “Cần mã từ hồ sơ” phải có mã đã đối chiếu;
                            không yêu cầu bệnh nhân tự đoán mã. Các nhóm NVSS
                            dùng phân loại của Hoa Kỳ.
                          </li>
                        </ol>
                      </details>
                    </div>
                    {groups.map((group) => (
                      <fieldset key={group} className="preterm-group">
                        <legend>{group}</legend>
                        <div className="preterm-fields">
                          {model.features
                            .filter((field) => field.group === group)
                            .map((field) => {
                              const entry = entries[field.key] ?? {
                                value: null,
                                unknown: false,
                              };
                              const valueError = entry.unknown
                                ? undefined
                                : predictionFieldError(field, entry.value);
                              const missing =
                                submitted &&
                                !entry.unknown &&
                                entry.value === null;
                              const invalid = !!valueError || missing;
                              return (
                                <div className="preterm-field" key={field.key}>
                                  <Form.Item
                                    label={
                                      <label htmlFor={`preterm-${field.key}`}>
                                        {field.label}
                                      </label>
                                    }
                                    validateStatus={
                                      invalid ? 'error' : undefined
                                    }
                                    help={
                                      valueError ??
                                      (missing
                                        ? 'Nhập giá trị hoặc chọn Chưa biết.'
                                        : undefined)
                                    }
                                  >
                                    {field.guide && (
                                      <p
                                        className="preterm-question"
                                        id={`preterm-${field.key}-question`}
                                      >
                                        Gợi ý hỏi: “{field.guide.question}”
                                      </p>
                                    )}
                                    {field.guide?.inputKind === 'code' && (
                                      <Tag color="gold">Cần mã từ hồ sơ</Tag>
                                    )}
                                    <PredictionFieldInput
                                      field={field}
                                      value={entry.value}
                                      disabled={entry.unknown || busy}
                                      invalid={invalid}
                                      onChange={(value) =>
                                        update(field.key, { value })
                                      }
                                    />
                                  </Form.Item>
                                  {field.guide && (
                                    <details
                                      className="preterm-field-guide"
                                      id={`preterm-${field.key}-help`}
                                    >
                                      <summary
                                        aria-label={`Cách nhập ${field.label}`}
                                      >
                                        Cách nhập
                                        {field.guide.unit
                                          ? ` · ${field.guide.unit}`
                                          : ''}
                                      </summary>
                                      <p>{field.guide.instruction}</p>
                                      {field.guide.sourceUrl && (
                                        <a
                                          href={field.guide.sourceUrl}
                                          target="_blank"
                                          rel="noreferrer"
                                        >
                                          Đối chiếu bảng mã CDC / NVSS
                                        </a>
                                      )}
                                    </details>
                                  )}
                                  <Checkbox
                                    checked={entry.unknown}
                                    disabled={busy}
                                    aria-label={`${field.key}: Chưa biết`}
                                    onChange={(event) =>
                                      update(field.key, {
                                        unknown: event.target.checked,
                                        value: null,
                                      })
                                    }
                                  >
                                    Chưa biết
                                  </Checkbox>
                                </div>
                              );
                            })}
                        </div>
                      </fieldset>
                    ))}
                    {submitted && known === 0 && (
                      <Alert
                        type="error"
                        title="Cần ít nhất một thông tin đã biết để gửi dự đoán."
                      />
                    )}
                    <div className="preterm-submit">
                      <Button onClick={reset} disabled={busy}>
                        Xóa biểu mẫu
                      </Button>
                      <Button
                        type="primary"
                        htmlType="submit"
                        loading={busy}
                        disabled={!model.ready}
                        icon={<ExperimentOutlined />}
                      >
                        Tính dự đoán
                      </Button>
                    </div>
                  </Form>
                </div>
              </div>

              <PredictionAssessment
                model={model}
                result={result}
                busy={busy}
                stageRef={assessmentRef}
                onEdit={editInputs}
                onReset={() => {
                  reset();
                  editInputs();
                }}
              />

              <details className="preterm-model-details">
                <summary>Thông tin mô hình và cách sử dụng</summary>
                <p>
                  Ngưỡng từ checkpoint:{' '}
                  <strong>{model.threshold.toFixed(6)}</strong>
                </p>
                <p>Dữ liệu huấn luyện: NAT2024 (Hoa Kỳ), nhóm thai đơn.</p>
                <p>
                  Mô hình dùng dữ liệu hồ sơ sinh; chưa được kiểm định cho dự
                  đoán sớm trong thai kỳ.
                </p>
                <p>
                  Kết quả áp dụng cho dữ liệu vừa gửi. Khi thay đổi đầu vào, cần
                  tính lại.
                </p>
                <p>
                  Biểu mẫu và kết quả chỉ giữ trong phiên hiện tại, chưa lưu vào
                  bệnh án.
                </p>
              </details>
            </div>
          </>
        )
      )}
    </section>
  );
}
