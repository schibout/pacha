    SELECT aia.invoice_id AS INVOICE_ID,
    aia.invoice_num AS INVOICE_NUM,
    aha.hold_lookup_code AS HOLD_LOOKUP_CODE,
    aha.attribute2 AS ITEM_KEY,
    aha.HOLD_DATE AS "DATE BLOCAGE",
    ppf.full_name AS FULL_NAME,
    fu.user_name AS USER_NAME,
    ppf.HIRE_DATE AS "DATE EMBAUCHE",
    ppf.D_TERMINATION_DATE AS "DATE SORTIE",
    fu.end_date AS DATE_FIN_COMPTE_ORACLE,
    PAV.D_SUPERVISOR_ID 
 AS "SUPERIEUR HIERARCHIQUE"
from wf_notifications wn, PER_PEOPLE_V7 ppf, ap_holds_all aha, ap_invoices_all aia , FND_USER fu, per_assignments_v7 pav
where wn.to_user = ppf.full_name
and ppf.person_id = pav.person_id 
and pav.effective_end_date = (select max (pav1.effective_end_date) from per_assignments_v7 pav1 where pav.person_id = pav1.person_id)
and aha.attribute2 = wn.ITEM_KEY
and aha.invoice_id = aia.invoice_id
and EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = aia.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
and fu.user_name=ppf.employee_number
and wn.message_type = 'DKA_CSP'
and wn.status = 'OPEN'
and aha.release_reason is null
and (ppf.D_TERMINATION_DATE < sysdate or fu.end_date < sysdate)
order by wn.notification_id