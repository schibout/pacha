/* Helios Liste des d�l�gations d'achat par fonctions et par �tablissement */
-- Ligne plage cat�gories du groupe d'approbation
select HAOU.NAME "OU"
       ,substr(HAOU.NAME,4,4) "St�"
       ,PJD.SEGMENT1 "Etab"
       ,PJD.SEGMENT2 "Fonction"
       ,PJ.NAME "Cl�"
       ,PJ.DATE_TO "Date fin"
       ,PJ.ATTRIBUTE3 "SSTR"
       ,to_number(PJ.ATTRIBUTE1) "Limite AP"
       ,PCGA.CONTROL_GROUP_NAME "Groupe Approb"
       ,PCGA.DESCRIPTION "Description"
       ,PPCA.START_DATE "D�but affect."
--       ,PPCA.END_DATE "Fin affect."
       ,PCF.CONTROL_FUNCTION_NAME "Type de document"
       ,PCGA.ENABLED_FLAG "Actif"
       ,decode(PCR.OBJECT_CODE,'DOCUMENT_TOTAL','Total Document','ITEM_CATEGORY_RANGE','Plage categories','Autre') "Objet"
       ,decode(PCR.RULE_TYPE_CODE,'INCLUDE','Inclure','EXCLUDE','Exclure','Autre') "Regle"
       ,PCR.AMOUNT_LIMIT "Limite"
       ,PCR.SEGMENT1_LOW||'.'||PCR.SEGMENT2_LOW||'.'||PCR.SEGMENT3_LOW||'.'||PCR.SEGMENT4_LOW "De"
       ,PCR.SEGMENT1_HIGH||'.'||PCR.SEGMENT2_HIGH||'.'||PCR.SEGMENT3_HIGH||'.'||PCR.SEGMENT4_HIGH "A"
       ,FU.USER_NAME "Fonction cr�e par"
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION) "Nom cr�ation fonction"
       ,PJ.CREATION_DATE "Date cr�ation fonction"
       ,FU1.USER_NAME "Fonction modif par"
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION) "Nom modif fonction"
       ,PJ.LAST_UPDATE_DATE "Date modif fonction"
       ,FU2.USER_NAME "Affectation cr�e par"
       ,decode (FU2.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU2.DESCRIPTION) "Nom cr�ation Affectation"
       ,PPCA.CREATION_DATE "Date cr�ation Affectation"
       ,FU3.USER_NAME "Affectation modif par"
       ,decode (FU3.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU3.DESCRIPTION) "Nom modif Affectation"
       ,PPCA.LAST_UPDATE_DATE "Date modif Affectation"
       ,FU4.USER_NAME "R�gle cr�e par"
       ,decode (FU4.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU4.DESCRIPTION) "Nom cr�ation R�gle"
       ,PCR.CREATION_DATE "Date cr�ation R�gle"
       ,FU5.USER_NAME "R�gle modif par"
       ,decode (FU5.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU5.DESCRIPTION) "Nom modif R�gle"
       ,PCR.LAST_UPDATE_DATE "Date modif R�gle"
from PO.PO_POSITION_CONTROLS_ALL PPCA
        inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PPCA.ORG_ID
        inner join HR.PER_JOBS PJ on  PPCA.JOB_ID= PJ.JOB_ID
        inner join HR.PER_JOB_DEFINITIONS PJD on PJD.JOB_DEFINITION_ID = PJ.JOB_DEFINITION_ID
        inner join PO.PO_CONTROL_GROUPS_ALL PCGA on (PCGA.CONTROL_GROUP_ID=PPCA.CONTROL_GROUP_ID 
                                                 and PCGA.ORG_ID=PPCA.ORG_ID)
        inner join PO.PO_CONTROL_FUNCTIONS PCF on PCF.CONTROL_FUNCTION_ID=PPCA.CONTROL_FUNCTION_ID
        left outer join PO.PO_CONTROL_RULES PCR on (PCR.CONTROL_GROUP_ID = PCGA.CONTROL_GROUP_ID 
                                                and PCR.OBJECT_CODE = 'ITEM_CATEGORY_RANGE')
        inner join APPLSYS.FND_USER FU on FU.USER_ID = PJ.CREATED_BY
        inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PJ.LAST_UPDATED_BY
        inner join APPLSYS.FND_USER FU2 on FU2.USER_ID = PPCA.CREATED_BY
        inner join APPLSYS.FND_USER FU3 on FU3.USER_ID = PPCA.LAST_UPDATED_BY
        inner join APPLSYS.FND_USER FU4 on FU4.USER_ID = PCR.CREATED_BY
        inner join APPLSYS.FND_USER FU5 on FU5.USER_ID = PCR.LAST_UPDATED_BY
where (PPCA.END_DATE is null or trunc(PPCA.END_DATE) > trunc(sysdate) ) 
and (PJ.DATE_TO is null or trunc(PJ.DATE_TO) > trunc(sysdate) ) 
and exists (select 1 /* FILTRE SOCIETE 0597 */
              from HR.PER_ALL_ASSIGNMENTS_F PAAF0597, GL.GL_CODE_COMBINATIONS GCC0597 /* FILTRE SOCIETE 0597 */
             where PAAF0597.JOB_ID = PJ.JOB_ID /* FILTRE SOCIETE 0597 */
               and PAAF0597.PRIMARY_FLAG = 'Y' /* FILTRE SOCIETE 0597 */
               and trunc(sysdate) between PAAF0597.EFFECTIVE_START_DATE and PAAF0597.EFFECTIVE_END_DATE /* FILTRE SOCIETE 0597 */
               and GCC0597.CODE_COMBINATION_ID = PAAF0597.DEFAULT_CODE_COMB_ID /* FILTRE SOCIETE 0597 */
               and GCC0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
and substr (PJ.NAME,1,3) like (case when UPPER (NULL) is not null
                                    then UPPER (NULL)
                                    else '%' 
                               end)
union
-- Ligne total document du groupe d'approbation
select  HAOU.NAME
       ,substr(HAOU.NAME,4,4)
       ,PJD.SEGMENT1
       ,PJD.SEGMENT2 
       ,PJ.NAME
       ,PJ.DATE_TO 
       ,PJ.ATTRIBUTE3
       ,to_number(PJ.ATTRIBUTE1)
       ,PCGA.CONTROL_GROUP_NAME
       ,PCGA.DESCRIPTION 
       ,PPCA.START_DATE
--       ,PPCA.END_DATE
       ,PCF.CONTROL_FUNCTION_NAME
       ,PCGA.ENABLED_FLAG 
       ,decode(PCR.OBJECT_CODE,'DOCUMENT_TOTAL','Total Document','ITEM_CATEGORY_RANGE','Plage categories','Autre')
       ,decode(PCR.RULE_TYPE_CODE,'INCLUDE','Inclure','EXCLUDE','Exclure','Autre')
       ,PCR.AMOUNT_LIMIT
       ,PCR.SEGMENT1_LOW||'.'||PCR.SEGMENT2_LOW||'.'||PCR.SEGMENT3_LOW||'.'||PCR.SEGMENT4_LOW
       ,PCR.SEGMENT1_HIGH||'.'||PCR.SEGMENT2_HIGH||'.'||PCR.SEGMENT3_HIGH||'.'||PCR.SEGMENT4_HIGH
       ,FU.USER_NAME
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PJ.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PJ.LAST_UPDATE_DATE 
       ,FU2.USER_NAME 
       ,decode (FU2.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU2.DESCRIPTION) 
       ,PPCA.CREATION_DATE 
       ,FU3.USER_NAME 
       ,decode (FU3.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU3.DESCRIPTION) 
       ,PPCA.LAST_UPDATE_DATE
       ,FU4.USER_NAME 
       ,decode (FU4.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU4.DESCRIPTION) 
       ,PCR.CREATION_DATE 
       ,FU5.USER_NAME 
       ,decode (FU5.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU5.DESCRIPTION)N 
       ,PCR.LAST_UPDATE_DATE 
from PO.PO_POSITION_CONTROLS_ALL PPCA
        inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PPCA.ORG_ID
        inner join HR.PER_JOBS PJ on PPCA.JOB_ID = PJ.JOB_ID
        inner join HR.PER_JOB_DEFINITIONS PJD on PJD.JOB_DEFINITION_ID = PJ.JOB_DEFINITION_ID
        inner join PO.PO_CONTROL_GROUPS_ALL PCGA on (PCGA.CONTROL_GROUP_ID = PPCA.CONTROL_GROUP_ID 
                                                 and PCGA.ORG_ID=PPCA.ORG_ID)
        inner join PO.PO_CONTROL_FUNCTIONS PCF on PCF.CONTROL_FUNCTION_ID = PPCA.CONTROL_FUNCTION_ID
        left outer join PO.PO_CONTROL_RULES PCR on (PCR.CONTROL_GROUP_ID = PCGA.CONTROL_GROUP_ID 
                                                and PCR.OBJECT_CODE = 'DOCUMENT_TOTAL')
        inner join APPLSYS.FND_USER FU on FU.USER_ID = PJ.CREATED_BY
        inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PJ.LAST_UPDATED_BY
        inner join APPLSYS.FND_USER FU2 on FU2.USER_ID = PPCA.CREATED_BY
        inner join APPLSYS.FND_USER FU3 on FU3.USER_ID = PPCA.LAST_UPDATED_BY
        inner join APPLSYS.FND_USER FU4 on FU4.USER_ID = PCR.CREATED_BY
        inner join APPLSYS.FND_USER FU5 on FU5.USER_ID = PCR.LAST_UPDATED_BY
where (PPCA.END_DATE is null or trunc(PPCA.END_DATE) > trunc(sysdate) ) 
and (PJ.DATE_TO is null or trunc(PJ.DATE_TO) > trunc(sysdate) ) 
and exists (select 1 /* FILTRE SOCIETE 0597 */
              from HR.PER_ALL_ASSIGNMENTS_F PAAF0597, GL.GL_CODE_COMBINATIONS GCC0597 /* FILTRE SOCIETE 0597 */
             where PAAF0597.JOB_ID = PJ.JOB_ID /* FILTRE SOCIETE 0597 */
               and PAAF0597.PRIMARY_FLAG = 'Y' /* FILTRE SOCIETE 0597 */
               and trunc(sysdate) between PAAF0597.EFFECTIVE_START_DATE and PAAF0597.EFFECTIVE_END_DATE /* FILTRE SOCIETE 0597 */
               and GCC0597.CODE_COMBINATION_ID = PAAF0597.DEFAULT_CODE_COMB_ID /* FILTRE SOCIETE 0597 */
               and GCC0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
--and substr (PJ.NAME,1,2) = UPPER (:ETAB)
and substr (PJ.NAME,1,3) like (case when UPPER (NULL) is not null
                                    then UPPER (NULL)
                                    else '%' 
                               end)
--group by P.ATTRIBUTE2,U.USER_NAME,P.FULL_NAME,PJ.NAME,CG.CONTROL_GROUP_NAME,CG.DESCRIPTION,CF.CONTROL_FUNCTION_NAME,P.EFFECTIVE_END_DATE
union
-- Fonctions sans affectation de groupe
select  '#N/A'
       ,'#N/A'
       ,PJD.SEGMENT1
       ,PJD.SEGMENT2 
       ,PJ.NAME
       ,PJ.DATE_TO 
       ,PJ.ATTRIBUTE3
       ,to_number(PJ.ATTRIBUTE1)
       ,'N/A'
       ,'N/A' 
       ,null
--       ,null
       ,'N/A'
       ,'N/A'
       ,'N/A'
       ,'N/A'
       ,0
       ,'N/A'
       ,'N/A'
       ,FU.USER_NAME
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PJ.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PJ.LAST_UPDATE_DATE 
       ,'N/A'
       ,'N/A'
       ,Null
       ,'N/A'
       ,'N/A'
       ,Null
       ,'N/A'
       ,'N/A'
       ,Null
       ,'N/A'
       ,'N/A'
       ,Null
from HR.PER_JOBS PJ
        inner join HR.PER_JOB_DEFINITIONS PJD on PJD.JOB_DEFINITION_ID = PJ.JOB_DEFINITION_ID
        inner join APPLSYS.FND_USER FU on FU.USER_ID = PJ.CREATED_BY
        inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PJ.LAST_UPDATED_BY
where PJ.BUSINESS_GROUP_ID = 0
and (PJ.DATE_TO is null or trunc(PJ.DATE_TO) > trunc(sysdate) ) 
and exists (select 1 /* FILTRE SOCIETE 0597 */
              from HR.PER_ALL_ASSIGNMENTS_F PAAF0597, GL.GL_CODE_COMBINATIONS GCC0597 /* FILTRE SOCIETE 0597 */
             where PAAF0597.JOB_ID = PJ.JOB_ID /* FILTRE SOCIETE 0597 */
               and PAAF0597.PRIMARY_FLAG = 'Y' /* FILTRE SOCIETE 0597 */
               and trunc(sysdate) between PAAF0597.EFFECTIVE_START_DATE and PAAF0597.EFFECTIVE_END_DATE /* FILTRE SOCIETE 0597 */
               and GCC0597.CODE_COMBINATION_ID = PAAF0597.DEFAULT_CODE_COMB_ID /* FILTRE SOCIETE 0597 */
               and GCC0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
and not exists (select null 
                    from PO.PO_POSITION_CONTROLS_ALL PPCA
                    where PPCA.JOB_ID = PJ.JOB_ID)
and substr (PJ.NAME,1,2) like (case when UPPER (NULL) is not null
                            then UPPER (NULL)
                            else '%' end)
order by 1,3,4,9,12,14,17
;

