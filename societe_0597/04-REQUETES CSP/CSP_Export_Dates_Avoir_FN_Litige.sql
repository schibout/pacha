select distinct houa.name UO,
       ai.vendor_site_id VENDOR_SITE_ID,  
       ai.invoice_num NUMERO_AVOIR,
       ai.creation_date DATE_CREATION_AVOIR, 
       ai.invoice_date DATE_AVOIR,
       ai.invoice_id ID_AVOIR
from  hr_all_organization_units houa, ap_invoices_all ai
where ai.invoice_type_lookup_code ='CREDIT'
and houa.organization_id = ai.org_id
AND EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = ai.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */

and EXISTS (select 'X' from ap_invoices_all aia,
AP_PAYMENT_SCHEDULES_ALL APPSA
where   Aia.INVOICE_ID = APPSA.INVOICE_ID  AND APPSA.AMOUNT_REMAINING <> 0
and aia.invoice_type_lookup_code ='STANDARD'
and aia.vendor_site_id = ai.vendor_site_id
and EXISTS (select 'X' from ap_holds_all aha where aha.invoice_id = aia.invoice_id
and aha.hold_lookup_code like 'En litige%'
and aha.release_reason is null));
