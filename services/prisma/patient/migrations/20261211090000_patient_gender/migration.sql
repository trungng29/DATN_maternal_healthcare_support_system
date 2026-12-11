ALTER TABLE "patients"
ADD COLUMN "gender" VARCHAR(20);

ALTER TABLE "patients"
ADD CONSTRAINT "patients_gender_check"
CHECK ("gender" IS NULL OR "gender" IN ('FEMALE', 'MALE', 'OTHER'));

-- Existing demo patients represent pregnant patients; keep unrelated legacy records unknown.
UPDATE "patients"
SET "gender" = 'FEMALE'
WHERE "phone_number" IN (
  '0901000001', '0901234003', '0901234005', '0901234007',
  '0901234009', '0901234011', '0901234013', '0901234015',
  '0901234017', '0901234019', '0901234021', '0901234023',
  '0901234025', '0901234027'
);
