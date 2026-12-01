    select a.hold_id AS HOLD_ID,
    
b.attribute5 AS ATTRIBUTE5,
    
b.hold_lookup_code AS HOLD_LOOKUP_CODE,
    
a.creation_date AS DATE_TRANSFERT
from AP.ap_inv_aprvl_hist_all a , ap_holds_all b where response ='DKA_TRANSFERT_IVALUA'
and a.hold_id = b.hold_id
and EXISTS (select 'X' from ap_invoices_all aia, AP_PAYMENT_SCHEDULES_ALL APPSA where aia.invoice_id = a.invoice_id
and  Aia.INVOICE_ID = APPSA.INVOICE_ID  AND APPSA.AMOUNT_REMAINING <> 0  )