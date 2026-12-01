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
and sysdate > (select max(paf2.effective_end_date) from  per_all_people_f paf2 where paf2.person_id =paf.person_id
and paF2.person_type_id = 6)
and paf.effective_end_date = (select max(paf2.effective_end_date) from  per_all_people_f paf2 where paf2.person_id =paf.person_id
and paF2.person_type_id = 6))
