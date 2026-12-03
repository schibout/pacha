SELECT wias.item_type,
       wias.item_key,
       wpa.activity_name,
       aia.invoice_num,
       aia.wfapproval_status,
       aia.invoice_date,
       aia.invoice_amount,
       aia.amount_paid,
       aia.vendor_id,
       aps.vendor_name,
       hou.name org_name,
       wias.error_message
  FROM wf_item_activity_statuses wias,
       WF_PROCESS_ACTIVITIES     wpa,
       ap_invoices_all           aia,
       hr_operating_units        hou,
       ap_suppliers              aps
 WHERE wias.item_type = 'DKA_CSP'
   AND activity_status = 'ERROR'
   AND aia.invoice_id =
       substr(wias.item_key, 1, instr(wias.item_key, '_') - 1)
   AND aia.org_id = hou.organization_id
   and aia.vendor_id = aps.vendor_id
   AND wpa.instance_id = wias.process_activity
   AND EXISTS (SELECT NULL
          FROM wf_notifications
         WHERE message_type = 'WFERROR'
           AND status = 'OPEN'
        /*AND subject like '%DKA_CSP%'||wias.item_key||'%ORA-28115%'*/
        )
   AND EXISTS (SELECT NULL
          FROM ap_holds_all aha
         WHERE aha.invoice_id = aia.invoice_id
           AND attribute2 = wias.item_key
           AND aha.release_reason IS NULL)
   AND NOT EXISTS (select 'X'
          from ap_holds_all aha2
         where aha2.invoice_id = aia.invoice_id
           and aha2.hold_lookup_code like '%itige%'
           and aha2.release_reason is null)
   AND aia.wfapproval_status != 'WFAPPROVED'
