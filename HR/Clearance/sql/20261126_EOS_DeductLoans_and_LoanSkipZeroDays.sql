-- 2026-11-26
-- تصفية نهاية الخدمة: عمود DeductLoans + ترحيل قسط القرض عندما actualdays = 0
-- ملف يدوي متكافئ (idempotent). شغّله أنت على قاعدة HR.
-- لا يشغّل التطبيق هذا الملف تلقائياً.
-- تنبيه: جملة UPDATE الخاصة بـ EOServiceType تعيد ضبط deductloans = NOT isvacation عند إعادة التشغيل.

ALTER TABLE "EOServiceType" ADD COLUMN IF NOT EXISTS deductloans boolean NOT NULL DEFAULT false;
ALTER TABLE "EOServiceTrxH" ADD COLUMN IF NOT EXISTS deductloans boolean NULL;

UPDATE "EOServiceType"
SET deductloans = NOT COALESCE(isvacation, false);

-- الإجراء التالي مأخوذ من التعريف الحي (pg_get_functiondef) مع تعديل actualdays=0 فقط، بنفس التوقيع.
CREATE OR REPLACE PROCEDURE public.calc_loan_installments_to_finaldata(IN p_year integer, IN p_month integer, IN p_tenantid uuid, IN p_branchid uuid, IN p_slipid uuid, IN p_empid uuid DEFAULT NULL::uuid)
 LANGUAGE plpgsql
AS $procedure$
DECLARE
    rec RECORD;
    v_ok boolean;
    v_col_a text;
    v_col_b text;
BEGIN
    /* Ensure "FinalData" rows exist for each employee on this slip/month that has loan installments (same conflict target as calc_salary_fixed_element). */
    INSERT INTO "FinalData" (
        id, tenantid, branchid, slipid, empid, departmentid, jobid, year, month, actualdays,
        basicsalary, allowance1, allowance2, allowance3, allowance4, allowance5, allowance6, allowance7, allowance8, allowance9, allowance10,
        calcbasicsalary, calcallowance1, calcallowance2, calcallowance3, calcallowance4, calcallowance5, calcallowance6, calcallowance7, calcallowance8, calcallowance9, calcallowance10,
        deduction1, deduction2, deduction3, deduction4, deduction5, deduction6, deduction7, deduction8, deduction9, deduction10,
        calcdeduction1, calcdeduction2, calcdeduction3, calcdeduction4, calcdeduction5, calcdeduction6, calcdeduction7, calcdeduction8, calcdeduction9, calcdeduction10,
        fixed1, fixed2, fixed3, fixed4)
    SELECT DISTINCT
        gen_random_uuid(),
        h.tenantid,
        h.branchid,
        h.slipid,
        h.empid,
        NULL::uuid,
        NULL::uuid,
        p_year,
        p_month,
        NULL::integer,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0
    FROM "PayLoansF" f
    INNER JOIN "PayLoansH" h ON h.id = f.loanid
    WHERE f.installyear = p_year
      AND f.installmonth = p_month
      AND h.branchid = p_branchid
      AND h.slipid = p_slipid
      AND (p_tenantid IS NULL OR h.tenantid IS NOT DISTINCT FROM p_tenantid)
      AND (p_empid IS NULL OR h.empid = p_empid)
      AND f.cancelid IS NULL
      AND f.stopid IS NULL
      AND COALESCE(f.isdeleted, false) = false
      AND COALESCE(h.isdeleted, false) = false
      AND NOT EXISTS (
          SELECT 1
          FROM "FinalData" fdx
          WHERE fdx.tenantid IS NOT DISTINCT FROM h.tenantid
            AND fdx.branchid = h.branchid
            AND fdx.empid = h.empid
            AND fdx.year = p_year
            AND fdx.month = p_month
            AND fdx.slipid = h.slipid
      );

    /* Detail lines: sum installment value per element / sub-element into "FinalDataF". */
    INSERT INTO "FinalDataF" (id, tenantid, finaldataid, elementid, subelementid, calcamount, amount)
    SELECT
        gen_random_uuid(),
        agg.tenantid,
        agg.finaldataid,
        agg.elementid,
        agg.subelementid,
        agg.install_sum,
        agg.install_sum
    FROM (
        SELECT
            h.tenantid,
            fd.id AS finaldataid,
            h.elementid,
            h.subelementid,
            SUM(f.installvalue)::numeric(10, 2) AS install_sum
        FROM "PayLoansF" f
        INNER JOIN "PayLoansH" h ON h.id = f.loanid
        INNER JOIN "FinalData" fd ON fd.empid = h.empid
            AND fd.branchid = h.branchid
            AND fd.slipid = h.slipid
            AND fd.year = p_year
            AND fd.month = p_month
            AND fd.tenantid IS NOT DISTINCT FROM h.tenantid
        INNER JOIN "PayElements" pe ON pe.id = h.elementid AND COALESCE(pe.isdeleted, false) = false
        WHERE f.installyear = p_year
          AND f.installmonth = p_month
          AND h.branchid = p_branchid
          AND h.slipid = p_slipid
          AND (p_tenantid IS NULL OR h.tenantid IS NOT DISTINCT FROM p_tenantid)
          AND (p_empid IS NULL OR h.empid = p_empid)
          AND h.subelementid IS NOT NULL
          AND f.cancelid IS NULL
          AND f.stopid IS NULL
          AND COALESCE(f.isdeleted, false) = false
          AND COALESCE(h.isdeleted, false) = false
          AND COALESCE(fd.actualdays, -1) <> 0
        GROUP BY h.tenantid, fd.id, h.elementid, h.subelementid
    ) agg
    ON CONFLICT (tenantid, finaldataid, elementid, subelementid)
    DO UPDATE SET
        calcamount = EXCLUDED.calcamount,
        amount = EXCLUDED.amount;

    /* Header columns: map "PayElements".dbfieldname -> "FinalData" (loans without sub-element only).
       Only deduction1..10 / calcdeduction1..10; always set deductionN and calcdeductionN to the same sum (whether dbfieldname is deductionN or calcdeductionN). */
    FOR rec IN
        SELECT
            fd.id AS finaldata_id,
            lower(btrim(pe.dbfieldname::text)) AS col,
            SUM(f.installvalue)::numeric(10, 2) AS amt
        FROM "PayLoansF" f
        INNER JOIN "PayLoansH" h ON h.id = f.loanid
        INNER JOIN "FinalData" fd ON fd.empid = h.empid
            AND fd.branchid = h.branchid
            AND fd.slipid = h.slipid
            AND fd.year = p_year
            AND fd.month = p_month
            AND fd.tenantid IS NOT DISTINCT FROM h.tenantid
        INNER JOIN "PayElements" pe ON pe.id = h.elementid AND COALESCE(pe.isdeleted, false) = false
        WHERE f.installyear = p_year
          AND f.installmonth = p_month
          AND h.branchid = p_branchid
          AND h.slipid = p_slipid
          AND (p_tenantid IS NULL OR h.tenantid IS NOT DISTINCT FROM p_tenantid)
          AND (p_empid IS NULL OR h.empid = p_empid)
          AND f.cancelid IS NULL
          AND f.stopid IS NULL
          AND COALESCE(f.isdeleted, false) = false
          AND COALESCE(h.isdeleted, false) = false
          AND h.subelementid IS NULL
          AND COALESCE(fd.actualdays, -1) <> 0
        GROUP BY fd.id, lower(btrim(pe.dbfieldname::text))
    LOOP
        SELECT rec.col IN (
            'deduction1', 'deduction2', 'deduction3', 'deduction4', 'deduction5', 'deduction6', 'deduction7', 'deduction8', 'deduction9', 'deduction10',
            'calcdeduction1', 'calcdeduction2', 'calcdeduction3', 'calcdeduction4', 'calcdeduction5', 'calcdeduction6', 'calcdeduction7', 'calcdeduction8', 'calcdeduction9', 'calcdeduction10'
        ) INTO v_ok;

        IF v_ok THEN
            v_col_a := CASE WHEN rec.col ~ '^deduction(10|[1-9])$' THEN rec.col ELSE replace(rec.col, 'calcdeduction', 'deduction') END;
            v_col_b := CASE WHEN rec.col ~ '^calcdeduction(10|[1-9])$' THEN rec.col ELSE replace(rec.col, 'deduction', 'calcdeduction') END;
            EXECUTE format('UPDATE "FinalData" SET %I = $1, %I = $1 WHERE id = $2', v_col_a, v_col_b)
            USING rec.amt, rec.finaldata_id;
        END IF;
    END LOOP;

    UPDATE "PayLoansF" f
    SET calculated = true
    FROM "PayLoansH" h
    INNER JOIN "FinalData" fd ON fd.empid = h.empid
        AND fd.branchid = h.branchid
        AND fd.slipid = h.slipid
        AND fd.year = p_year
        AND fd.month = p_month
        AND fd.tenantid IS NOT DISTINCT FROM h.tenantid
    WHERE f.loanid = h.id
      AND f.installyear = p_year
      AND f.installmonth = p_month
      AND h.branchid = p_branchid
      AND h.slipid = p_slipid
      AND (p_tenantid IS NULL OR h.tenantid IS NOT DISTINCT FROM p_tenantid)
      AND (p_empid IS NULL OR h.empid = p_empid)
      AND f.cancelid IS NULL
      AND f.stopid IS NULL
      AND COALESCE(f.isdeleted, false) = false
      AND COALESCE(h.isdeleted, false) = false
      AND COALESCE(fd.actualdays, -1) <> 0;

    /* موظف موقوف طوال الشهر (actualdays = 0): لا يُخصم القسط ولا يُعلَّم calculated،
       ويُرحَّل القسط شهراً واحداً ليُلتقط في حساب الشهر التالي. */
    UPDATE "PayLoansF" f
    SET installyear = CASE WHEN f.installmonth = 12 THEN f.installyear + 1 ELSE f.installyear END,
        installmonth = CASE WHEN f.installmonth = 12 THEN 1 ELSE f.installmonth + 1 END
    FROM "PayLoansH" h
    INNER JOIN "FinalData" fd ON fd.empid = h.empid
        AND fd.branchid = h.branchid
        AND fd.slipid = h.slipid
        AND fd.year = p_year
        AND fd.month = p_month
        AND fd.tenantid IS NOT DISTINCT FROM h.tenantid
    WHERE f.loanid = h.id
      AND f.installyear = p_year
      AND f.installmonth = p_month
      AND h.branchid = p_branchid
      AND h.slipid = p_slipid
      AND (p_tenantid IS NULL OR h.tenantid IS NOT DISTINCT FROM p_tenantid)
      AND (p_empid IS NULL OR h.empid = p_empid)
      AND f.cancelid IS NULL
      AND f.stopid IS NULL
      AND COALESCE(f.isdeleted, false) = false
      AND COALESCE(h.isdeleted, false) = false
      AND COALESCE(f.calculated, false) = false
      AND fd.actualdays = 0;


UPDATE "PayLoansH" h
SET remainamont = COALESCE(x.remain_amount, 0),
    remaininstallcount = COALESCE(x.remain_count, 0)
FROM (
    SELECT 
        f.loanid,

        /* Sum of remaining (active) installments */
        SUM(CASE 
                WHEN f.calculated = false
                     AND f.cancelid IS NULL
                     AND f.stopid IS NULL
                THEN f.installvalue
                ELSE 0
            END)::numeric(8,2) AS remain_amount,

        /* Count of remaining (active) installments */
        COUNT(CASE 
                WHEN f.calculated = false
                     AND f.cancelid IS NULL
                     AND f.stopid IS NULL
                THEN 1
            END) AS remain_count

    FROM "PayLoansF" f
    GROUP BY f.loanid
) x
WHERE h.id = x.loanid
  AND h.branchid = p_branchid
  AND h.slipid = p_slipid
  AND (p_tenantid IS NULL OR h.tenantid IS NOT DISTINCT FROM p_tenantid)
  AND (p_empid IS NULL OR h.empid = p_empid);
END;
$procedure$
