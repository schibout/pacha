/* Formatted on 04/02/2015 09:42:36 (QP5 v5.256.13226.35510) */
/* Extraction Helios Achats Employ�es actifs */
WITH S
     AS (SELECT PAPF2.PERSON_ID,
                PAPF2.EMPLOYEE_NUMBER,
                PAPF2.FULL_NAME,
                HAOU2.NAME ATTRIBUTE1,
                PJ2.NAME,
                PAPF2.EFFECTIVE_END_DATE SUP_END_DATE
           FROM HR.PER_ALL_PEOPLE_F PAPF2
                INNER JOIN HR.PER_ALL_ASSIGNMENTS_F PAAF2
                   ON PAAF2.PERSON_ID = PAPF2.PERSON_ID
                LEFT OUTER JOIN HR.PER_JOBS PJ2 ON PJ2.JOB_ID = PAAF2.JOB_ID
                INNER JOIN HR.HR_ALL_ORGANIZATION_UNITS HAOU2
                   ON HAOU2.ORGANIZATION_ID = PAAF2.ORGANIZATION_ID
          WHERE     PAPF2.BUSINESS_GROUP_ID = 0
                AND PAPF2.PERSON_TYPE_ID IN (6, 125)
                AND PAPF2.EFFECTIVE_END_DATE =
                       (SELECT MAX (PAPF1.EFFECTIVE_END_DATE)
                          FROM HR.PER_ALL_PEOPLE_F PAPF1
                         WHERE     PAPF1.PERSON_ID = PAPF2.PERSON_ID
                               AND PAPF1.PERSON_TYPE_ID IN (6, 125))
                AND PAAF2.EFFECTIVE_END_DATE =
                       (SELECT MAX (PAAF1.EFFECTIVE_END_DATE)
                          FROM HR.PER_ALL_ASSIGNMENTS_F PAAF1
                         WHERE PAAF1.PERSON_ID = PAAF2.PERSON_ID)
                AND PJ2.OBJECT_VERSION_NUMBER =
                       (SELECT MAX (PJ1.OBJECT_VERSION_NUMBER)
                          FROM HR.PER_JOBS PJ1
                         WHERE PJ1.JOB_ID = PJ2.JOB_ID)
         UNION ALL                
         SELECT PAPF21.PERSON_ID,
                PAPF21.EMPLOYEE_NUMBER,
                PAPF21.FULL_NAME,
                HAOU21.NAME,
                NULL,
                PAPF21.EFFECTIVE_END_DATE 
           FROM HR.PER_ALL_PEOPLE_F PAPF21
                INNER JOIN HR.PER_ALL_ASSIGNMENTS_F PAAF21
                   ON PAAF21.PERSON_ID = PAPF21.PERSON_ID
                INNER JOIN HR.HR_ALL_ORGANIZATION_UNITS HAOU21
                   ON HAOU21.ORGANIZATION_ID = PAAF21.ORGANIZATION_ID
          WHERE     PAPF21.BUSINESS_GROUP_ID = 0
                AND PAPF21.PERSON_TYPE_ID IN (6, 125)
                AND PAPF21.EFFECTIVE_END_DATE =
                       (SELECT MAX (PAPF11.EFFECTIVE_END_DATE)
                          FROM HR.PER_ALL_PEOPLE_F PAPF11
                         WHERE     PAPF11.PERSON_ID = PAPF21.PERSON_ID
                               AND PAPF11.PERSON_TYPE_ID IN (6, 125))
                AND PAAF21.EFFECTIVE_END_DATE =
                       (SELECT MAX (PAAF11.EFFECTIVE_END_DATE)
                          FROM HR.PER_ALL_ASSIGNMENTS_F PAAF11
                         WHERE PAAF11.PERSON_ID = PAAF21.PERSON_ID)
                AND PAAF21.JOB_ID is null),
     S1
     AS (SELECT PAPF3.PERSON_ID,
                PAPF3.EMPLOYEE_NUMBER,
                PAPF3.FULL_NAME,
                HAOU3.NAME ATTRIBUTE1,
                PJ3.NAME,
                PAPF3.EFFECTIVE_END_DATE SUP_END_DATE
           FROM HR.PER_ALL_PEOPLE_F PAPF3
                INNER JOIN HR.PER_ALL_ASSIGNMENTS_F PAAF3
                   ON PAAF3.PERSON_ID = PAPF3.PERSON_ID
                LEFT OUTER JOIN HR.PER_JOBS PJ3 ON PJ3.JOB_ID = PAAF3.JOB_ID
                INNER JOIN HR.HR_ALL_ORGANIZATION_UNITS HAOU3
                   ON HAOU3.ORGANIZATION_ID = PAAF3.ORGANIZATION_ID
          WHERE     PAPF3.BUSINESS_GROUP_ID = 0
                AND PAPF3.PERSON_TYPE_ID IN (6, 125)
                AND PAPF3.EFFECTIVE_END_DATE =
                       (SELECT MAX (PAPF2.EFFECTIVE_END_DATE)
                          FROM HR.PER_ALL_PEOPLE_F PAPF2
                         WHERE     PAPF2.PERSON_ID = PAPF3.PERSON_ID
                               AND PAPF2.PERSON_TYPE_ID = 6)
                AND PAAF3.EFFECTIVE_END_DATE =
                       (SELECT MAX (PAAF2.EFFECTIVE_END_DATE)
                          FROM HR.PER_ALL_ASSIGNMENTS_F PAAF2
                         WHERE PAAF2.PERSON_ID = PAAF3.PERSON_ID)
                AND PJ3.OBJECT_VERSION_NUMBER =
                       (SELECT MAX (PJ2.OBJECT_VERSION_NUMBER)
                          FROM HR.PER_JOBS PJ2
                         WHERE PJ2.JOB_ID = PJ3.JOB_ID)
         UNION ALL
         SELECT PAPF31.PERSON_ID,
                PAPF31.EMPLOYEE_NUMBER,
                PAPF31.FULL_NAME,
                HAOU31.NAME,
                NULL,
                PAPF31.EFFECTIVE_END_DATE SUP_END_DATE
           FROM HR.PER_ALL_PEOPLE_F PAPF31
                INNER JOIN HR.PER_ALL_ASSIGNMENTS_F PAAF31
                   ON PAAF31.PERSON_ID = PAPF31.PERSON_ID
                INNER JOIN HR.HR_ALL_ORGANIZATION_UNITS HAOU31
                   ON HAOU31.ORGANIZATION_ID = PAAF31.ORGANIZATION_ID
          WHERE     PAPF31.BUSINESS_GROUP_ID = 0
                AND PAPF31.PERSON_TYPE_ID IN (6, 125)
                AND PAPF31.EFFECTIVE_END_DATE =
                       (SELECT MAX (PAPF21.EFFECTIVE_END_DATE)
                          FROM HR.PER_ALL_PEOPLE_F PAPF21
                         WHERE     PAPF21.PERSON_ID = PAPF31.PERSON_ID
                               AND PAPF21.PERSON_TYPE_ID = 6)
                AND PAAF31.EFFECTIVE_END_DATE =
                       (SELECT MAX (PAAF21.EFFECTIVE_END_DATE)
                          FROM HR.PER_ALL_ASSIGNMENTS_F PAAF21
                         WHERE PAAF21.PERSON_ID = PAAF31.PERSON_ID)
                AND PAAF31.JOB_ID is null)
  SELECT PAPF.EMPLOYEE_NUMBER "Matricule",
         PAPF.LAST_NAME "Nom",
         PAPF.FIRST_NAME "Prenom",
         PAPF.ATTRIBUTE2 "R�gion",
         PAAF.ASS_ATTRIBUTE1 "St�",
         HAOU.NAME "Centre finance",
         PAAF.ASS_ATTRIBUTE5 "T�che Finance",
         GLE.SHORT_NAME "SOB",
         PAPF.ATTRIBUTE11 "ID GXP",
         PAPF.FULL_NAME "Nom complet",
--         PAPF.DATE_OF_BIRTH "Date naissance",
--         PAPF.NATIONAL_IDENTIFIER "N� SS",
         PAPF.WORK_TELEPHONE "N Telephone",
         PAPF.ATTRIBUTE5 "Fax",
         PAPF.ATTRIBUTE4 "Portable",
         PAPF.EMAIL_ADDRESS "Email",
         PJ.NAME "Fonction",
         PAAF.ASS_ATTRIBUTE6 "Fonction compl.",
         PJ.ATTRIBUTE3 "SSTR",
         PAPF.EFFECTIVE_START_DATE "Date Deb Employ�",
         case 
              when PAPF.EFFECTIVE_END_DATE = to_date('31/12/4712','DD/MM/YYYY')
              then null
              else PAPF.EFFECTIVE_END_DATE
         end "Date Fin Employe",
         PAAF.EFFECTIVE_START_DATE "Date Deb Affect.",
         case 
              when PAAF.EFFECTIVE_END_DATE = to_date('31/12/4712','DD/MM/YYYY')
              then null
              else PAAF.EFFECTIVE_END_DATE
         end "Date Fin Affect.",
         S.EMPLOYEE_NUMBER "N Superviseur PO",
         S.FULL_NAME "Superviseur PO",
         S.ATTRIBUTE1 "Centre Fin. Sup.",
         S.NAME "Fonction Superviseur PO",
         case 
              when S.SUP_END_DATE = to_date('31/12/4712','DD/MM/YYYY')
              then null
              else S.SUP_END_DATE
         end "Date Fin Superviseur PO",
         S1.EMPLOYEE_NUMBER "N Superviseur AP",
         S1.FULL_NAME "Superviseur AP",
         S1.ATTRIBUTE1 "Centre Fin. Sup. AP",
         S1.NAME "Fonction Superviseur AP",
          case 
              when S1.SUP_END_DATE = to_date('31/12/4712','DD/MM/YYYY')
              then null
              else S1.SUP_END_DATE
         end "Date Fin Superviseur AP",
         DECODE (PA.AGENT_ID, NULL, 'Non', 'Oui') "Ach.",
         PV.SEGMENT1 "Num. Fournisseur",
         PV.END_DATE_ACTIVE "Fin fournisseur",
         DECODE (FU.USER_ID, NULL, 'Non', 'Oui') "User",
         FU.USER_NAME "Code user",
         FU.DESCRIPTION "Nom User",
         FU.LAST_LOGON_DATE "Derni�re connexion",
         FU.END_DATE "Fin User",
         PAPF.CREATION_DATE "Date Cr�a empl",
         to_date(PAPF.ATTRIBUTE10,'YYYY/MM/DD HH24:MI:SS') "Derniere export",
         PAPF.LAST_UPDATE_DATE "Date M�J empl.",
         FU1.USER_NAME "User M�J empl.",
         DECODE (FU1.USER_NAME,
                 'ANONYMOUS', 'Anonyme',
                 'EXPLOITATION', 'Exploitation',
                 'APPSMGR', 'T�che planifi�e',
                 FU1.DESCRIPTION)
            "Nom M�J empl.",
         PAAF.CREATION_DATE "Date Cr�a affect.",
         PAAF.LAST_UPDATE_DATE "Date M�J affect.",
         FU2.USER_NAME "User M�J affect.",
         DECODE (FU2.USER_NAME,
                 'ANONYMOUS', 'Anonyme',
                 'EXPLOITATION', 'Exploitation',
                 'APPSMGR', 'T�che planifi�e',
                 FU2.DESCRIPTION)
            "Nom M�J affect.",
         FU.LAST_UPDATE_DATE "Date M�J user",
         FU3.USER_NAME "User M�J user",
         DECODE (FU3.USER_NAME,
                 'ANONYMOUS', 'Anonyme',
                 'EXPLOITATION', 'Exploitation',
                 'APPSMGR', 'T�che planifi�e',
                 FU3.DESCRIPTION)
            "Nom M�J user"
    FROM HR.PER_ALL_PEOPLE_F PAPF
         INNER JOIN HR.PER_ALL_ASSIGNMENTS_F PAAF ON PAAF.PERSON_ID = PAPF.PERSON_ID
         LEFT OUTER JOIN GL.GL_LEDGERS GLE on GLE.LEDGER_ID = PAAF.SET_OF_BOOKS_ID
         LEFT OUTER JOIN HR.PER_JOBS PJ ON PJ.JOB_ID = PAAF.JOB_ID
         LEFT OUTER JOIN PO.PO_AGENTS PA ON PA.AGENT_ID = PAPF.PERSON_ID
         LEFT OUTER JOIN APPLSYS.FND_USER FU ON FU.EMPLOYEE_ID = PAPF.PERSON_ID
         LEFT OUTER JOIN AP.AP_SUPPLIERS PV ON PV.EMPLOYEE_ID = PAPF.PERSON_ID
         LEFT OUTER JOIN S ON S.PERSON_ID = PAAF.SUPERVISOR_ID -- Superviseur PO
         LEFT OUTER JOIN S1 ON S1.PERSON_ID = PAAF.ASS_ATTRIBUTE3 -- Superviseur AP
         INNER JOIN APPLSYS.FND_USER FU1 ON FU1.USER_ID = PAAF.LAST_UPDATED_BY
         INNER JOIN APPLSYS.FND_USER FU2 ON FU2.USER_ID = PAPF.LAST_UPDATED_BY
         LEFT OUTER JOIN APPLSYS.FND_USER FU3 ON FU3.USER_ID = FU.LAST_UPDATED_BY
         LEFT OUTER JOIN HR.HR_ALL_ORGANIZATION_UNITS HAOU ON HAOU.ORGANIZATION_ID = PAAF.ORGANIZATION_ID
   WHERE     PAPF.BUSINESS_GROUP_ID = 0
         AND EXISTS (SELECT 1 FROM GL.GL_CODE_COMBINATIONS GCC0597 WHERE GCC0597.CODE_COMBINATION_ID = PAAF.DEFAULT_CODE_COMB_ID AND GCC0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
         AND ((NULL IS NULL 
             AND PAPF.ATTRIBUTE2 LIKE '%' )
              OR (NULL IS NOT NULL 
             AND  PAPF.ATTRIBUTE2 like NULL))
         AND PAPF.PERSON_TYPE_ID IN (6, 125)
         AND PAPF.EFFECTIVE_END_DATE =
                (SELECT MAX (PAPF1.EFFECTIVE_END_DATE)
                   FROM HR.PER_ALL_PEOPLE_F PAPF1
                  WHERE     PAPF1.PERSON_ID = PAPF.PERSON_ID
                        AND PAPF1.PERSON_TYPE_ID IN (6, 125))
         AND PAAF.EFFECTIVE_END_DATE =
                (SELECT MAX (PAAF1.EFFECTIVE_END_DATE)
                   FROM HR.PER_ALL_ASSIGNMENTS_F PAAF1
                  WHERE     PAAF1.PERSON_ID = PAAF.PERSON_ID
                        AND PAPF.PERSON_TYPE_ID IN (6, 125))
         AND PJ.OBJECT_VERSION_NUMBER = (SELECT MAX (PJ1.OBJECT_VERSION_NUMBER)
                                           FROM HR.PER_JOBS PJ1
                                          WHERE PJ1.JOB_ID = PJ.JOB_ID)
         AND PAPF.EMPLOYEE_NUMBER not in  ('1','REPRISE')
         AND TRUNC (PAPF.EFFECTIVE_END_DATE) >
                ADD_MONTHS (TRUNC (SYSDATE), -12)
--         AND PAPF.ATTRIBUTE2 in ('DS')
 UNION ALL
  SELECT PAPF4.EMPLOYEE_NUMBER ,
         PAPF4.LAST_NAME ,
         PAPF4.FIRST_NAME ,
         PAPF4.ATTRIBUTE2 ,
         PAAF4.ASS_ATTRIBUTE1 ,
         HAOU4.NAME ,
         PAAF4.ASS_ATTRIBUTE5,
         GLE.SHORT_NAME ,
         PAPF4.ATTRIBUTE11 ,
         PAPF4.FULL_NAME ,
--         PAPF4.DATE_OF_BIRTH ,
--         PAPF4.NATIONAL_IDENTIFIER ,
         PAPF4.WORK_TELEPHONE ,
         PAPF4.ATTRIBUTE5 ,
         PAPF4.ATTRIBUTE4 ,
         PAPF4.EMAIL_ADDRESS,
         NULL ,
         NULL,
         Null,
         PAPF4.EFFECTIVE_START_DATE ,
         case 
              when PAPF4.EFFECTIVE_END_DATE = to_date('31/12/4712','DD/MM/YYYY')
              then null
              else PAPF4.EFFECTIVE_END_DATE
         end ,
         PAAF4.EFFECTIVE_START_DATE ,
         case 
              when PAAF4.EFFECTIVE_END_DATE = to_date('31/12/4712','DD/MM/YYYY')
              then null
              else PAAF4.EFFECTIVE_END_DATE
         end ,
         S.EMPLOYEE_NUMBER ,
         S.FULL_NAME ,
         S.ATTRIBUTE1 ,
         S.NAME ,
         case 
              when S.SUP_END_DATE = to_date('31/12/4712','DD/MM/YYYY')
              then null
              else S.SUP_END_DATE
         end ,
         S1.EMPLOYEE_NUMBER ,
         S1.FULL_NAME ,
         S1.ATTRIBUTE1 ,
         S1.NAME ,
          case 
              when S1.SUP_END_DATE = to_date('31/12/4712','DD/MM/YYYY')
              then null
              else S1.SUP_END_DATE
         end ,
         DECODE (PA4.AGENT_ID, NULL, 'Non', 'Oui') ,
         PV4.SEGMENT1 ,
         PV4.END_DATE_ACTIVE ,
         DECODE (FU4.USER_ID, NULL, 'Non', 'Oui') ,
         FU4.USER_NAME ,
         FU4.DESCRIPTION ,
         FU4.LAST_LOGON_DATE ,
         FU4.END_DATE ,
         PAPF4.CREATION_DATE ,
         to_date(PAPF4.ATTRIBUTE10,'YYYY/MM/DD HH24:MI:SS') ,
         PAPF4.LAST_UPDATE_DATE ,
         FU41.USER_NAME ,
         DECODE (FU41.USER_NAME,
                 'ANONYMOUS', 'Anonyme',
                 'EXPLOITATION', 'Exploitation',
                 'APPSMGR', 'T�che planifi�e',
                 FU41.DESCRIPTION),
         PAAF4.CREATION_DATE ,
         PAAF4.LAST_UPDATE_DATE ,
         FU42.USER_NAME ,
         DECODE (FU42.USER_NAME,
                 'ANONYMOUS', 'Anonyme',
                 'EXPLOITATION', 'Exploitation',
                 'APPSMGR', 'T�che planifi�e',
                 FU42.DESCRIPTION),
         FU4.LAST_UPDATE_DATE ,
         FU43.USER_NAME ,
         DECODE (FU43.USER_NAME,
                 'ANONYMOUS', 'Anonyme',
                 'EXPLOITATION', 'Exploitation',
                 'APPSMGR', 'T�che planifi�e',
                 FU43.DESCRIPTION)
    FROM HR.PER_ALL_PEOPLE_F PAPF4
         INNER JOIN HR.PER_ALL_ASSIGNMENTS_F PAAF4 ON PAAF4.PERSON_ID = PAPF4.PERSON_ID
         LEFT OUTER JOIN GL.GL_LEDGERS GLE on GLE.LEDGER_ID = PAAF4.SET_OF_BOOKS_ID
         LEFT OUTER JOIN PO.PO_AGENTS PA4 ON PA4.AGENT_ID = PAPF4.PERSON_ID
         LEFT OUTER JOIN APPLSYS.FND_USER FU4 ON FU4.EMPLOYEE_ID = PAPF4.PERSON_ID
         LEFT OUTER JOIN AP.AP_SUPPLIERS PV4 ON PV4.EMPLOYEE_ID = PAPF4.PERSON_ID
         LEFT OUTER JOIN S ON S.PERSON_ID = PAAF4.SUPERVISOR_ID -- Superviseur PO
         LEFT OUTER JOIN S1 ON S1.PERSON_ID = PAAF4.ASS_ATTRIBUTE3 -- Superviseur AP
         INNER JOIN APPLSYS.FND_USER FU41 ON FU41.USER_ID = PAAF4.LAST_UPDATED_BY
         INNER JOIN APPLSYS.FND_USER FU42 ON FU42.USER_ID = PAPF4.LAST_UPDATED_BY
         LEFT OUTER JOIN APPLSYS.FND_USER FU43 ON FU43.USER_ID = FU4.LAST_UPDATED_BY
         LEFT OUTER JOIN HR.HR_ALL_ORGANIZATION_UNITS HAOU4 ON HAOU4.ORGANIZATION_ID = PAAF4.ORGANIZATION_ID
   WHERE     PAPF4.BUSINESS_GROUP_ID = 0
         AND EXISTS (SELECT 1 FROM GL.GL_CODE_COMBINATIONS GCC0597 WHERE GCC0597.CODE_COMBINATION_ID = PAAF4.DEFAULT_CODE_COMB_ID AND GCC0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
         AND ((NULL IS NULL 
             AND PAPF4.ATTRIBUTE2 LIKE '%' )
              OR (NULL IS NOT NULL 
             AND  PAPF4.ATTRIBUTE2 like NULL))
         AND PAPF4.PERSON_TYPE_ID IN (6, 125)
         AND PAPF4.EFFECTIVE_END_DATE =
                (SELECT MAX (PAPF41.EFFECTIVE_END_DATE)
                   FROM HR.PER_ALL_PEOPLE_F PAPF41
                  WHERE     PAPF41.PERSON_ID = PAPF4.PERSON_ID
                        AND PAPF41.PERSON_TYPE_ID IN (6, 125))
         AND PAAF4.EFFECTIVE_END_DATE =
                (SELECT MAX (PAAF41.EFFECTIVE_END_DATE)
                   FROM HR.PER_ALL_ASSIGNMENTS_F PAAF41
                  WHERE     PAAF41.PERSON_ID = PAAF4.PERSON_ID
                        AND PAPF4.PERSON_TYPE_ID IN (6, 125))
         AND PAAF4.JOB_ID is null
         AND PAPF4.EMPLOYEE_NUMBER not in  ('1','REPRISE')
         AND TRUNC (PAPF4.EFFECTIVE_END_DATE) >
                ADD_MONTHS (TRUNC (SYSDATE), -12)
ORDER BY 1
;