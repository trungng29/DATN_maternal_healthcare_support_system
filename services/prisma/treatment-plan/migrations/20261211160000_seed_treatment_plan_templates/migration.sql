-- Starter templates for clinician-selected care instructions.
-- References: WHO nutrition counselling, NHS Your baby's movements, CDC Hear Her.
INSERT INTO "treatment_plan_templates"
    ("id", "category", "title", "content", "sort_order", "updated_at")
VALUES
    ('fb964cdc-5693-482c-8891-908c18b0c701', 'DIET',
     'Ăn uống đa dạng',
     'Ăn đa dạng các nhóm thực phẩm theo hướng dẫn dinh dưỡng đã trao đổi trong buổi khám. Báo lại nếu chế độ ăn khó thực hiện để được điều chỉnh.',
     10, CURRENT_TIMESTAMP),
    ('fb964cdc-5693-482c-8891-908c18b0c702', 'DIET',
     'Ghi nhật ký ăn uống',
     'Ghi lại bữa ăn và những món gây khó chịu. Mang ghi chép đến lần khám tiếp theo để trao đổi với bác sĩ.',
     20, CURRENT_TIMESTAMP),
    ('fb964cdc-5693-482c-8891-908c18b0c703', 'FETAL_MONITORING',
     'Theo dõi thai máy',
     'Khi đã cảm nhận được thai máy, hãy để ý nhịp cử động thường ngày của bé. Liên hệ ngay cơ sở sản khoa nếu bé cử động ít hơn, ngừng cử động hoặc có thay đổi rõ so với bình thường.',
     30, CURRENT_TIMESTAMP),
    ('fb964cdc-5693-482c-8891-908c18b0c704', 'FETAL_MONITORING',
     'Mang kết quả theo dõi thai',
     'Mang theo sổ khám thai và kết quả siêu âm, xét nghiệm đã thực hiện khi đi tái khám để bác sĩ đối chiếu.',
     40, CURRENT_TIMESTAMP),
    ('fb964cdc-5693-482c-8891-908c18b0c705', 'MATERNAL_HEALTH',
     'Ghi lại triệu chứng',
     'Ghi thời điểm bắt đầu và diễn biến của các triệu chứng cần theo dõi theo hướng dẫn của bác sĩ. Mang ghi chép khi tái khám.',
     50, CURRENT_TIMESTAMP),
    ('fb964cdc-5693-482c-8891-908c18b0c706', 'MATERNAL_HEALTH',
     'Tái khám theo lịch',
     'Tái khám theo lịch đã hẹn. Nếu cần đổi lịch hoặc chưa rõ nội dung cần chuẩn bị, liên hệ cơ sở khám để được hướng dẫn.',
     60, CURRENT_TIMESTAMP),
    ('fb964cdc-5693-482c-8891-908c18b0c707', 'EMERGENCY_WARNING',
     'Ra máu hoặc rỉ dịch âm đạo',
     'Liên hệ ngay cơ sở sản khoa nếu có ra máu hoặc rỉ dịch âm đạo trong thai kỳ để được đánh giá sớm.',
     70, CURRENT_TIMESTAMP),
    ('fb964cdc-5693-482c-8891-908c18b0c708', 'EMERGENCY_WARNING',
     'Đau bụng dữ dội hoặc khó thở',
     'Đi cấp cứu ngay nếu đau bụng dữ dội, đau ngực hoặc khó thở. Báo cho nhân viên y tế biết đang mang thai.',
     80, CURRENT_TIMESTAMP)
ON CONFLICT ("id") DO NOTHING;
