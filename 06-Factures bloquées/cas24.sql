select aia.* from ap_invoices_all aia, ap_holds_all aha
where aia.invoice_id =aha.invoice_id
and aha.hold_lookup_code ='Blocage Fres RIB'
and aha.release_reason is null
and aia.wfapproval_status ='WFAPPROVED';