    select name AS NAME,
    
       invoice_id AS INVOICE_ID,
    
       invoice_num AS INVOICE_NUM,
    
       invoice_amount AS INVOICE_AMOUNT,
    
       Date_echeance AS DATE_ECHEANCE,
    
       hold_lookup_code AS HOLD_LOOKUP_CODE,
    
       Date_creation_blocage
 AS DATE_CREATION_BLOCAGE
from (select houa.name,
               aia.invoice_id,
               aia.invoice_num,
               aia.invoice_amount,
               apsa.due_date       Date_echeance,
               t1.hold_lookup_code,
               t1.creation_date    Date_creation_blocage
          from (select (select quantity_received
                          from po_line_locations_all pla
                         where pla.line_location_id = aha.line_location_id) Qte_recue,
                       (select quantity_billed
                          from po_line_locations_all pla
                         where pla.line_location_id = aha.line_location_id) Qte_facture,
                       aha.invoice_id,
                       aha.hold_lookup_code,
                       aha.creation_date
                  from ap_holds_all aha
                 where aha.release_reason is null
                   and aha.release_lookup_code is null
                   and attribute2 is not null
                   and nvl(aha.attribute4, 'N') <> 'Y'
                   and NOT EXISTS (select 'X'
                          from wf_notifications wf
                         where wf.item_key = aha.attribute2
                           and status = 'OPEN')
                   and NOT EXISTS (select 'X'
                          from wf_notifications wf
                         where substr(wf.item_key,
                                      1,
                                      instr(wf.item_key, '_') - 1) =
                               aha.invoice_id
                           and status = 'OPEN'
                           and wf.message_type = 'DKA_CSP')
                   and NOT EXISTS
                 (select 'X'
                          from ap_holds_all aha3
                         where aha3.invoice_id = aha.invoice_id
                           and nvl(aha3.attribute4, 'N') = 'Y'
                           and aha3.release_reason is null
                           and aha3.release_lookup_code is null)
                   and NOT EXISTS
                 (select 'X'
                          from ap_holds_all aha2
                         where aha2.invoice_id = aha.invoice_id
                           and aha2.hold_lookup_code like 'En litige%')) t1
          join ap_invoices_all aia
            on t1.invoice_id = aia.invoice_id
          join hr_all_organization_units houa
            on houa.organization_id = aia.org_id
          join ap_payment_schedules_all apsa
            on apsa.invoice_id = aia.invoice_id
         where nvl(t1.qte_recue - qte_facture, 1) > 0 and EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = aia.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */)