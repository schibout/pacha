/* Formatted on 28/02/2022 17:07:21 (QP5 v5.365) */
SET SERVEROUTPUT ON SIZE 1000000;

DECLARE
    CURSOR CUR_LINE IS
        SELECT DISTINCT FU.USER_ID,
                        FU.USER_NAME,
                        PAP.FULL_NAME,
                        PAP.ATTRIBUTE2,
                        PAA.ASS_ATTRIBUTE5,
                        HAOU.NAME,
                        FU.LAST_LOGON_DATE
          FROM FND_USER                     FU,
               AK_WEB_USER_SEC_ATTR_VALUES  AWU1,
               PER_PEOPLE_V7                PAP,
               PER_ALL_ASSIGNMENTS_F        PAA,
               HR_ALL_ORGANIZATION_UNITS    HAOU
         WHERE     FU.USER_ID = AWU1.WEB_USER_ID
               AND PAP.PERSON_ID = FU.EMPLOYEE_ID
               AND PAP.D_TERMINATION_DATE < SYSDATE
               AND NOT EXISTS
                       (SELECT 1
                          FROM AK_WEB_USER_SEC_ATTR_VALUES AWU2
                         WHERE     AWU2.ATTRIBUTE_CODE = 'DKA_TYPE_PROFIL'
                               AND AWU2.VARCHAR2_VALUE = 'SYS'
                               AND AWU2.WEB_USER_ID = FU.USER_ID) -- exclusion des profils de type SYS
               --< OBE R12
               AND PAP.PERSON_ID = PAA.PERSON_ID
               AND TRUNC (PAA.EFFECTIVE_START_DATE) =
                   (SELECT MAX (TRUNC (B.EFFECTIVE_START_DATE))
                      FROM PER_ALL_ASSIGNMENTS_F B
                     WHERE B.PERSON_ID = PAA.PERSON_ID)
               AND HAOU.ORGANIZATION_ID = PAA.ORGANIZATION_ID
               AND (   TRUNC (FU.END_DATE) =
                       TO_DATE ('01/01/2003', 'DD/MM/YYYY')
                    OR FU.END_DATE IS NULL)
               ;

    REC_LINE              CUR_LINE%ROWTYPE;
    PN_COUNT_EUSERS       NUMBER;
    PN_COUNT_EUSERS_ERR   NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE (
        'SOX : RAPPORT DES UTILISATEURS DESACTIVES LE ' || SYSDATE);
    PN_COUNT_EUSERS := 0;
    PN_COUNT_EUSERS_ERR := 0;

    OPEN CUR_LINE;

    LOOP
        FETCH CUR_LINE INTO REC_LINE;

        EXIT WHEN CUR_LINE%NOTFOUND;

        BEGIN
            UPDATE FND_USER
               SET END_DATE = SYSDATE, LAST_UPDATE_DATE = SYSDATE
             WHERE USER_ID = REC_LINE.USER_ID;

            PN_COUNT_EUSERS := PN_COUNT_EUSERS + 1;

            DBMS_OUTPUT.PUT_LINE (
                   RPAD (REC_LINE.USER_NAME, 16, ' ')
                || ' - '
                || RPAD (REC_LINE.FULL_NAME, 50, ' ')
                || ' - '
                || RPAD (REC_LINE.ATTRIBUTE2, 10, ' ')
                || ' - '
                || RPAD (REC_LINE.NAME, 10, ' ')
                || ' - '
                || RPAD (REC_LINE.ASS_ATTRIBUTE5, 12, ' ')
                || ' - '
                || RPAD (REC_LINE.LAST_LOGON_DATE, 20, ' '));
        EXCEPTION
            WHEN OTHERS
            THEN
                PN_COUNT_EUSERS_ERR := PN_COUNT_EUSERS_ERR + 1;
                DBMS_OUTPUT.PUT_LINE (
                    'ERREUR : ' || SQLCODE || ' est survenue.');
                DBMS_OUTPUT.PUT_LINE (SQLERRM);
                DBMS_OUTPUT.PUT_LINE ('FAILURE');
        END;
    END LOOP;

    CLOSE CUR_LINE;

    DBMS_OUTPUT.PUT_LINE ('');
    DBMS_OUTPUT.PUT_LINE (
           'Nombre d utilisateurs d�sactiv�s pour les comptes des employ�s sortis : '
        || PN_COUNT_EUSERS);
    DBMS_OUTPUT.PUT_LINE (
           'Nombre d utilisateurs en erreur pour les comptes des employ�s sortis : '
        || PN_COUNT_EUSERS_ERR);
EXCEPTION
    WHEN OTHERS
    THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE ('ERREUR : ' || SQLCODE || ' est survenue.');
        DBMS_OUTPUT.PUT_LINE (SQLERRM);
        DBMS_OUTPUT.PUT_LINE ('FAILURE');
END;
/