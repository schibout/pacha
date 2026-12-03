    select  t1.name AS NAME,
    
t1.invoice_id AS INVOICE_ID,
    
t1.invoice_num AS INVOICE_NUM,
    
t1.approver_comments AS APPROVER_COMMENTS,
    
aha1.HELD_BY AS HELD_BY,
    
t1.VENDOR_NAME AS VENDOR_NAME,
    
t1.VENDOR_ID AS VENDOR_ID
from (select houa.name, aia.invoice_id, aia.invoice_num, aiapha.approver_comments , aiapha.hold_id, asi.VENDOR_ID , asi.VENDOR_NAME
from ap_invoices_all aia, APPS.ap_inv_aprvl_hist_all aiapha , hr_all_organization_units houa, AP_SUPPLIERS asi, po_headers_all po, ap_invoice_lines_all al
where aia.invoice_id = aiapha.invoice_id
and aia.invoice_id = al.invoice_id
and po.po_header_id = al.po_header_id
and houa.organization_id = aia.org_id
and 1 = (select count(1) from ap_holds_all aha where aha.invoice_id = aia.invoice_id
and aha.release_lookup_code is null)
and EXISTS (select 'X' from ap_holds_all aha where aha.invoice_id = aia.invoice_id
and aha.release_lookup_code is null and aha.hold_lookup_code ='En attente')
and aiapha.response ='DKA_APPROVE'
and asi.VENDOR_ID = aia.VENDOR_ID
and po.segment1 not like 'ST%'
and EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = aia.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
) t1 ,ap_holds_all aha1
where NOT EXISTS (select 'X' from ap_holds_all aha, wf_notifications wf where aha.invoice_id = t1.invoice_id
and aha.release_reason is null and aha.attribute2 = wf.item_key and wf.status ='OPEN') 
AND aha1.invoice_id = t1.invoice_id
and aha1.hold_id = t1.hold_id