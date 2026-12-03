select WRR.RULE_ID "ID r�gle"
        ,decode(WRR.ACTION,'FORWARD','D�l�guer','TRANSFER','tranf�re') "Action"
        ,decode(WRR.MESSAGE_TYPE,'DKASDNOT','DKASDNOT','POAPPRV','Commande PO','REQAPPRV','Demande d''achat','XXVE_CSP','Approbation Facture CSP','Tout') "Type de notification"
        ,WRR.MESSAGE_NAME "Nom message"
        ,WRR.BEGIN_DATE "Date d�but"
        ,WRR.END_DATE "Date fin"
        ,PAPF.ATTRIBUTE2 "Asc.2"
        ,WRR.ROLE "Matricule �metteur" 
        ,FU1.DESCRIPTION "Nom �metteur"
        ,FU1.END_DATE "Fin user �metteur" 
        ,to_date(decode(trunc(papf2.effective_end_date), to_date('31/12/4712','DD/MM/YYYY'),'', to_char(papf2.effective_end_date,'DD/MM/YYYY')),'DD/MM/YYYY') "Fin �metteur"
        ,WRR.ACTION_ARGUMENT "Matricule destinataire"
        ,case when substr(WRR.ACTION_ARGUMENT,1,9) = 'HZ_PARTY:'
                then 'PARTY'
                else 'USER'
         end "Type dest."
        ,case when substr(WRR.ACTION_ARGUMENT,1,9) = 'HZ_PARTY:'
                then HP.PARTY_NAME
                else FU.DESCRIPTION
         end "Nom destinataire"
        ,FU.END_DATE "Fin user Destin."
        ,to_date(decode(trunc(papf.effective_end_date), to_date('31/12/4712','DD/MM/YYYY'),'', to_char(papf.effective_end_date,'DD/MM/YYYY')),'DD/MM/YYYY') "Fin Destin."
        ,translate(translate(translate(translate(WRR.RULE_COMMENT, chr(9), ' '), chr(10), ' '), chr(13), ' '), chr(34), ' ') "Commentaire"
from applsys.wf_routing_rules wrr 
        ,applsys.fnd_user fu 
        ,applsys.fnd_user fu1
        ,HR.PER_ALL_PEOPLE_F PAPF
        ,HR.PER_ALL_PEOPLE_F PAPF2
        ,AR.HZ_PARTIES HP
where FU.USER_NAME (+) = WRR.ACTION_ARGUMENT
  and HP.PARTY_ID (+) = decode(substr(WRR.ACTION_ARGUMENT,1,8),'HZ_PARTY',to_number(substr(WRR.ACTION_ARGUMENT,10,6)),null)
  and FU1.USER_NAME (+) = WRR.ROLE
  and PAPF.PERSON_ID (+) =  FU.EMPLOYEE_ID
  AND PAPF.PERSON_TYPE_ID = 6
  and PAPF.BUSINESS_GROUP_ID = 0
  AND PAPF.EFFECTIVE_END_DATE =
       (SELECT MAX (PAPF1.EFFECTIVE_END_DATE)
          FROM HR.PER_ALL_PEOPLE_F PAPF1
         WHERE   PAPF1.PERSON_ID = PAPF.PERSON_ID
               AND PAPF1.PERSON_TYPE_ID IN (6, 125))
  and PAPF2.PERSON_ID (+) =  FU1.EMPLOYEE_ID
  AND PAPF2.PERSON_TYPE_ID = 6
  and PAPF2.BUSINESS_GROUP_ID = 0
  AND PAPF2.EFFECTIVE_END_DATE =
       (SELECT MAX (PAPF3.EFFECTIVE_END_DATE)
          FROM HR.PER_ALL_PEOPLE_F PAPF3
         WHERE   PAPF3.PERSON_ID = PAPF2.PERSON_ID
               AND PAPF3.PERSON_TYPE_ID IN (6, 125))
and  (NULL IS NULL 
        AND PAPF.ATTRIBUTE2 LIKE '%' 
         OR NULL IS NOT NULL 
        AND PAPF.ATTRIBUTE2 LIKE NULL)  
and exists (select 1 /* FILTRE SOCIETE 0597 */
              from HR.PER_ALL_ASSIGNMENTS_F PAAF0597, GL.GL_CODE_COMBINATIONS GCC0597 /* FILTRE SOCIETE 0597 */
             where PAAF0597.PERSON_ID = FU1.EMPLOYEE_ID /* FILTRE SOCIETE 0597 */
               and PAAF0597.PRIMARY_FLAG = 'Y' /* FILTRE SOCIETE 0597 */
               and PAAF0597.EFFECTIVE_END_DATE = (select max(PAAF0597B.EFFECTIVE_END_DATE) from HR.PER_ALL_ASSIGNMENTS_F PAAF0597B where PAAF0597B.PERSON_ID = PAAF0597.PERSON_ID and PAAF0597B.PRIMARY_FLAG = 'Y') /* FILTRE SOCIETE 0597 */
               and GCC0597.CODE_COMBINATION_ID = PAAF0597.DEFAULT_CODE_COMB_ID /* FILTRE SOCIETE 0597 */
               and GCC0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
--and (WRR.END_DATE is null or WRR.END_DATE > trunc(sysdate) )
order by 1
;