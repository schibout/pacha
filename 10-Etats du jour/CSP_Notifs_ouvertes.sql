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