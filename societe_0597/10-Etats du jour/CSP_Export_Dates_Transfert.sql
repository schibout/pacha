    select a.hold_id AS HOLD_ID,
    
b.attribute5 AS ATTRIBUTE5,
    
b.hold_lookup_code AS HOLD_LOOKUP_CODE,
    
a.creation_date AS DATE_TRANSFERT
from AP.ap_inv_aprvl_hist_all a , ap_holds_all b where response ='DKA_TRANSFERT_IVALUA'
and a.hold_id = b.hold_id
and EXISTS (select 'X' from ap_invoices_all aia, AP_PAYMENT_SCHEDULES_ALL APPSA where aia.invoice_id = a.invoice_id
and  Aia.INVOICE_ID = APPSA.INVOICE_ID  AND APPSA.AMOUNT_REMAINING <> 0  )
and EXISTS (select 1 from ap_invoices_all aia0597, gl_code_combinations gcc0597 where aia0597.invoice_id = a.invoice_id and gcc0597.code_combination_id = aia0597.accts_pay_code_combination_id and gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */