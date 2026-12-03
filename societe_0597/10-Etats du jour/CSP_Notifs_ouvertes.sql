    select wfn.NOTIFICATION_ID AS ID_NOTIFICATION,
    
                'FACTURES_AP' AS SOURCE,
    
wfn.MESSAGE_TYPE AS TYPE_WF,
    
wfn.MESSAGE_NAME AS TYPE_NOTIFICATION,
    
wfn.STATUS AS STATUT_NOTIFICATION,
    
wfn.BEGIN_DATE AS DATE_DEBUT_NOTIF,
    
wfn.DUE_DATE AS DATE_FIN_NOTIF,
    
wfn.TO_USER AS PROPRIETAIRE_NOTIF,
    
case when wfn.TO_USER  not like 'CSP%'
then 
wfn.recipient_role 
else null
end AS IDENTIFIANT_PROPRIETAIRE_NOTIF,
    
wfn.SUBJECT AS INTITULE_NOTIF,
    
wfn.LANGUAGE AS LANGUE,
    
wfn.context AS CONTEXT,
    
-- SUBSTR(wfn.context, INSTR(wfn.context, ':')+1, INSTR(wfn.context, '_',1, 2)-INSTR(wfn.context, ':')-1),
aia.invoice_id AS ID_FACTURE,
    
aia.invoice_num AS NUMERO_FACTURE,
    
aia.invoice_amount AS MONTANT_TTC,
    
aia.org_id AS ID_UO_FACTURE,
    
aia.pay_group_lookup_code AS CLASSE_REGLT_FACTURE,
    
aia.attribute13 AS NUM_COMMANDE_XEROX,
    
hr.name AS NOM_UO_FACTURE,
    
asp.segment1 AS NUMERO_FRS,
    
asp.vendor_name AS NOM_FRS,
    
(select min(to_char(apsa.due_date, 'DD/MM/YYYY')) from ap_payment_schedules_all apsa where apsa.invoice_id = aia.invoice_id and apsa.payment_status_flag !='Y') 
 AS DATE_ECHEANCE

from wf_notifications wfn,
ap_invoices_all aia,
hr_all_organization_units hr,
ap_suppliers asp
where wfn.message_type ='DKA_CSP'
and wfn.status ='OPEN'
and wfn.message_name not like '%OI%'
and SUBSTR(wfn.context, INSTR(wfn.context, ':')+1, INSTR(wfn.context, '_',1, 2)-INSTR(wfn.context, ':')-1)= to_char(aia.invoice_id)
and aia.org_id = hr.organization_id 
and aia.vendor_id = asp.vendor_id

and EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = aia.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
union

select wfn.NOTIFICATION_ID as ID_NOTIFICATION,

'OPEN_INTERFACE_AP' AS SOURCE,

wfn.MESSAGE_TYPE AS TYPE_WF,
    
wfn.MESSAGE_NAME AS TYPE_NOTIFICATION,
    
wfn.STATUS AS STATUT_NOTIFICATION,
    
wfn.BEGIN_DATE AS DATE_DEBUT_NOTIF,
    
wfn.DUE_DATE AS DATE_FIN_NOTIF,
    
wfn.TO_USER AS PROPRIETAIRE_NOTIF,
    
case when wfn.TO_USER  not like 'CSP%'
then 
wfn.recipient_role 
else null
end AS IDENTIFIANT_PROPRIETAIRE_NOTIF,
    
wfn.SUBJECT AS INTITULE_NOTIF,
    
wfn.LANGUAGE AS LANGUE,
    
wfn.context AS CONTEXT,
    
-- SUBSTR(wfn.context, INSTR(wfn.context, ':')+1, INSTR(wfn.context, '_',1, 2)-INSTR(wfn.context, ':')-1),
aia.invoice_id AS ID_FACTURE,
    
aia.invoice_num AS NUMERO_FACTURE,
    
aia.invoice_amount AS MONTANT_TTC,
    
aia.org_id AS ID_UO_FACTURE,
    
aia.pay_group_lookup_code AS CLASSE_REGLT_FACTURE,
    
aia.attribute13 AS NUM_COMMANDE_XEROX,
    
hr.name AS NOM_UO_FACTURE,
    
asp.segment1 AS NUMERO_FRS,
    
asp.vendor_name AS NOM_FRS,

' ' as DATE_ECHEANCE

from wf_notifications wfn,

ap_invoices_interface aia,

hr_all_organization_units hr, ap_suppliers asp

where wfn.message_type ='DKA_CSP'

and wfn.status ='OPEN'

and wfn.message_name like '%OI%'

and SUBSTR(wfn.context, INSTR(wfn.context, ':')+1, INSTR(wfn.context, '_',1, 2)-INSTR(wfn.context, ':')-1)= to_char(aia.invoice_id)

and aia.org_id = hr.organization_id 

and aia.vendor_id = asp.vendor_id (+)
and (EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = aia.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') OR EXISTS (SELECT 1 FROM ap_invoice_lines_interface aili0597, gl_code_combinations gcc0597 WHERE aili0597.invoice_id = aia.invoice_id AND gcc0597.code_combination_id = aili0597.dist_code_combination_id AND gcc0597.segment1 = '0597') OR (aia.accts_pay_code_combination_id IS NULL AND NOT EXISTS (SELECT 1 FROM ap_invoice_lines_interface aili0597 WHERE aili0597.invoice_id = aia.invoice_id AND aili0597.dist_code_combination_id IS NOT NULL) AND aia.org_id IN (SELECT DISTINCT pda.org_id FROM po_distributions_all pda, gl_code_combinations g WHERE pda.code_combination_id = g.code_combination_id AND g.segment1 = '0597'))) /* FILTRE SOCIETE 0597 */