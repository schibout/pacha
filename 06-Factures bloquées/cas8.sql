select aia.invoice_id,
 aia.invoice_num,
 aia.creation_date,
 aia.invoice_amount,
 aia.amount_paid,
 aia.terms_date,
 aia.source,
 aia.invoice_type_lookup_code,
 aha.*
from ap_invoices_all aia, ap_holds_all aha
where aia.invoice_id = aha.invoice_id
and aia.wfapproval_status = 'WFAPPROVED'
and aha.release_lookup_code is null
and aia.source != 'REPRISE'
and aia.attribute9 != 'RPF'
and not exists (select 1 from ap_holds_all aha1
where aha.invoice_id = aha1.invoice_id
and aha1.invoice_id = aia.invoice_id
and aha.hold_lookup_code like '%litige%')
