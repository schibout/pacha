select a.hold_id, b.attribute5, b.hold_lookup_code, a.creation_date Date_transfert from AP.ap_inv_aprvl_hist_all a , ap_holds_all b where response ='DKA_TRANSFERT_IVALUA'
and a.hold_id = b.hold_id
and EXISTS (select 'X' from ap_invoices_all aia, AP_PAYMENT_SCHEDULES_ALL APPSA where aia.invoice_id = a.invoice_id
and  Aia.INVOICE_ID = APPSA.INVOICE_ID  AND APPSA.AMOUNT_REMAINING <> 0  )