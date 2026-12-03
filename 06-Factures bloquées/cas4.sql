select  t1.name ,
t1.invoice_id,
t1.invoice_num,
t1.approver_comments,
aha1.HELD_BY,
t1.VENDOR_NAME,
t1.VENDOR_ID from (select houa.name, aia.invoice_id, aia.invoice_num, aiapha.approver_comments , aiapha.hold_id, asi.VENDOR_ID , asi.VENDOR_NAME
from ap_invoices_all aia, APPS.ap_inv_aprvl_hist_all aiapha , hr_all_organization_units houa, AP_SUPPLIERS asi
where aia.invoice_id = aiapha.invoice_id
and houa.organization_id = aia.org_id
and 1 = (select count(1) from ap_holds_all aha where aha.invoice_id = aia.invoice_id
and aha.release_lookup_code is null)
and EXISTS (select 'X' from ap_holds_all aha where aha.invoice_id = aia.invoice_id
and aha.release_lookup_code is null and aha.hold_lookup_code ='En attente')
and aiapha.response ='DKA_APPROVE'
and asi.VENDOR_ID = aia.VENDOR_ID
) t1 ,ap_holds_all aha1
where NOT EXISTS (select 'X' from ap_holds_all aha, wf_notifications wf where aha.invoice_id = t1.invoice_id
and aha.release_reason is null and aha.attribute2 = wf.item_key and wf.status ='OPEN') 
--and aha1.invoice_id =8334565
AND aha1.invoice_id = t1.invoice_id
and aha1.hold_id = t1.hold_id
