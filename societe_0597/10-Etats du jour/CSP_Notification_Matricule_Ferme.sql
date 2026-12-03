select NOTIFICATION_ID,
ITEM_KEY,
RECIPIENT_ROLE,
SUBJECT,
END_DATE,
Nplus1 as "N+1",
Date_fin as "N+1 Date de fin",
TYPE 
from 
(select Wf.notification_id, wf.item_key, wf.recipient_role, wf.subject, fnd.end_date, (SELECT fu_superieur.user_name

          from per_all_people_f      pap,
               per_all_assignments_f paf,
               per_all_people_f      superieur,
               fnd_user              fu,
               fnd_user              fu_superieur
         where fu.user_name =  wf.recipient_role
           and fu.employee_id = pap.person_id 
           and paf.person_id = pap.person_id
           and superieur.person_id = paf.ass_attribute3
           and sysdate between superieur.effective_start_date and
               nvl(superieur.effective_end_date, sysdate)
           and fu_superieur.employee_id = superieur.person_id
           and rownum = 1) Nplus1, (SELECT superieur.effective_end_date

          from per_all_people_f      pap,
               per_all_assignments_f paf,
               per_all_people_f      superieur,
               fnd_user              fu,
               fnd_user              fu_superieur
         where fu.user_name =  wf.recipient_role
           and fu.employee_id = pap.person_id 
           and paf.person_id = pap.person_id
           and superieur.person_id = paf.ass_attribute3
           and sysdate between superieur.effective_start_date and
               nvl(superieur.effective_end_date, sysdate)
           and fu_superieur.employee_id = superieur.person_id
           and rownum = 1) Date_fin, 'Compte_Oracle_Desactive' as TYpe from wf_notifications wf, fnd_user fnd where status ='OPEN'  and message_type ='DKA_CSP'
and fnd.user_name = wf.recipient_role 
and fnd.end_date is not null
and ((wf.message_name NOT LIKE '%OI%' AND EXISTS (SELECT 1 FROM ap_invoices_all aia0597, gl_code_combinations gcc0597 WHERE TO_CHAR(aia0597.invoice_id) = SUBSTR(wf.item_key, 1, INSTR(wf.item_key, '_') - 1) AND gcc0597.code_combination_id = aia0597.accts_pay_code_combination_id AND gcc0597.segment1 = '0597')) OR (wf.message_name LIKE '%OI%' AND EXISTS (SELECT 1 FROM ap_invoices_interface aii0597 WHERE TO_CHAR(aii0597.invoice_id) = SUBSTR(wf.item_key, 1, INSTR(wf.item_key, '_') - 1) AND (EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = aii0597.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') OR EXISTS (SELECT 1 FROM ap_invoice_lines_interface aili0597, gl_code_combinations gcc0597 WHERE aili0597.invoice_id = aii0597.invoice_id AND gcc0597.code_combination_id = aili0597.dist_code_combination_id AND gcc0597.segment1 = '0597') OR (aii0597.accts_pay_code_combination_id IS NULL AND NOT EXISTS (SELECT 1 FROM ap_invoice_lines_interface aili0597 WHERE aili0597.invoice_id = aii0597.invoice_id AND aili0597.dist_code_combination_id IS NOT NULL) AND aii0597.org_id IN (SELECT DISTINCT pda.org_id FROM po_distributions_all pda, gl_code_combinations g WHERE pda.code_combination_id = g.code_combination_id AND g.segment1 = '0597')))))) /* FILTRE SOCIETE 0597 */
union
select  Wf.notification_id, wf.item_key, wf.recipient_role, wf.subject,paf.effective_end_date , (SELECT fu_superieur.user_name

          from per_all_people_f      pap,
               per_all_assignments_f paf,
               per_all_people_f      superieur,
               fnd_user              fu,
               fnd_user              fu_superieur
         where fu.user_name =  wf.recipient_role
           and fu.employee_id = pap.person_id 
           and paf.person_id = pap.person_id
           and superieur.person_id = paf.ass_attribute3
           and sysdate between superieur.effective_start_date and
               nvl(superieur.effective_end_date, sysdate)
           and fu_superieur.employee_id = superieur.person_id
           and rownum = 1) Nplus1 , (SELECT superieur.effective_end_date

          from per_all_people_f      pap,
               per_all_assignments_f paf,
               per_all_people_f      superieur,
               fnd_user              fu,
               fnd_user              fu_superieur
         where fu.user_name =  wf.recipient_role
           and fu.employee_id = pap.person_id 
           and paf.person_id = pap.person_id
           and superieur.person_id = paf.ass_attribute3
           and sysdate between superieur.effective_start_date and
               nvl(superieur.effective_end_date, sysdate)
           and fu_superieur.employee_id = superieur.person_id
           and rownum = 1) Date_fin ,
           'Compte_employe_Desactive' as TYpe  
           from wf_notifications wf , per_all_people_f paf where status ='OPEN'  and message_type ='DKA_CSP'
and paf.employee_number = wf.recipient_role
and person_type_id = 6
and ((wf.message_name NOT LIKE '%OI%' AND EXISTS (SELECT 1 FROM ap_invoices_all aia0597, gl_code_combinations gcc0597 WHERE TO_CHAR(aia0597.invoice_id) = SUBSTR(wf.item_key, 1, INSTR(wf.item_key, '_') - 1) AND gcc0597.code_combination_id = aia0597.accts_pay_code_combination_id AND gcc0597.segment1 = '0597')) OR (wf.message_name LIKE '%OI%' AND EXISTS (SELECT 1 FROM ap_invoices_interface aii0597 WHERE TO_CHAR(aii0597.invoice_id) = SUBSTR(wf.item_key, 1, INSTR(wf.item_key, '_') - 1) AND (EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = aii0597.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') OR EXISTS (SELECT 1 FROM ap_invoice_lines_interface aili0597, gl_code_combinations gcc0597 WHERE aili0597.invoice_id = aii0597.invoice_id AND gcc0597.code_combination_id = aili0597.dist_code_combination_id AND gcc0597.segment1 = '0597') OR (aii0597.accts_pay_code_combination_id IS NULL AND NOT EXISTS (SELECT 1 FROM ap_invoice_lines_interface aili0597 WHERE aili0597.invoice_id = aii0597.invoice_id AND aili0597.dist_code_combination_id IS NOT NULL) AND aii0597.org_id IN (SELECT DISTINCT pda.org_id FROM po_distributions_all pda, gl_code_combinations g WHERE pda.code_combination_id = g.code_combination_id AND g.segment1 = '0597')))))) /* FILTRE SOCIETE 0597 */
and sysdate > (select max(paf2.effective_end_date) from  per_all_people_f paf2 where paf2.person_id =paf.person_id
and paF2.person_type_id = 6)
and paf.effective_end_date = (select max(paf2.effective_end_date) from  per_all_people_f paf2 where paf2.person_id =paf.person_id
and paF2.person_type_id = 6))
