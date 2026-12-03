select distinct houa.name,
aia.invoice_id,
 aia.invoice_num,
 aipah.creation_date ,
 aia.attribute13,
replace(aipah.approver_comments, CHR(13),''),
 substr(aipah.approver_comments,instr(aipah.approver_comments , 'TF' )+3,10 ),
(select completion_date from pa_tasks pt where pt.task_number =substr(aipah.approver_comments, instr(aipah.approver_comments , 'TF' )+3,10 ))
from ap_invoices_all aia, ap_inv_aprvl_hist_all aipah, hr_all_organization_units houa
where EXISTS (select 'X' from ap_holds_all aha 
where aha.invoice_id = aia.invoice_id  and aha.hold_lookup_code ='LINE VARIANCE'
and aha.release_lookup_code is null and aha.attribute2 is not null)
and aia.invoice_id = aipah.invoice_id 
and houa.organization_id = aia.org_id
and aipah.response = 'DKA_ACCEPTE_IVALUA'
and EXISTS (select 'X' from ap_inv_aprvl_hist_all a2 where a2.invoice_id = aia.invoice_id and a2.response = 'DKA_APPROVE' and a2.approver_comments like 'En attente%')
