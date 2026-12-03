    SELECT cbb.BANK_NAME AS BANQUE,
    
                  cbb.BANK_BRANCH_NAME AS AGENCE,
    
                  CBA.BANK_ACCOUNT_NAME AS COMPTE,
    
                  CBA.IBAN_NUMBER AS IBAN,
    
                  RLA.CURRENCY_CODE AS DEVISE,
    
                  RLA.LINE_TYPE AS MVT,
    
                  RLA.BANK_TRANSACTION_CODE AS OPÉ,
    
                  RLA.LINE_DATE AS "Date Opé",
    
                  RLA.BANK_DATE AS "Date Val.",
    
                  RLA.CHECK_NUMBER AS "Num. Règl",
    
                  RLA.REFERENCE1 AS "Ref.",
    
                  RLA.DESCRIPTION AS Libellé,
    
                  RLA.AMOUNT AS MONTANT,
    
                  RLA.REFERENCE2 AS "Réf. 2",
    
                  RLA.REFERENCE3 AS "Réf. 3",
    
                  RLA.REFERENCE4 AS "Réf. 4",
    
                  RLA.REFERENCE5 AS "Réf. 5",
    
                  RLA.REFERENCE6 AS "Réf. 6",
    
                  RLA.MATCHING_STATUS AS STATUS,
    
                  RLA.MATCHING_DATE AS "Date Rappro.",
    
                  RLA.MATCHING_REF AS "Ref. Rappro.",
    
                  RLA.MATCHING_TYPE AS TYPE,
    
                  RLA.MATCHING_SYSDATE AS "Rapproché le",
    
                  RLA.FREE_COMMENT AS COMMENTAIRE,
    
                  RLA.LONG_DESCRIPTION 
 AS "Libellé long"
FROM RB_LINES_ALL         RLA
             join CE_BANK_ACCOUNTS     CBA on (RLA.BANK_ACCOUNT_ID = CBA.BANK_ACCOUNT_ID)
             join CE_BANK_BRANCHES_V   cbb on (cbb.branch_party_id = CBA.BANK_BRANCH_ID)
             join GL_CODE_COMBINATIONS GCC on (GCC.CODE_COMBINATION_ID = CBA.ASSET_CODE_COMBINATION_ID)
            WHERE CBA.BANK_ACCOUNT_ID = nvl(null, CBA.BANK_ACCOUNT_ID)
              AND RLA.BANK_TRANSACTION_CODE = nvl(null, RLA.BANK_TRANSACTION_CODE)
              AND RLA.LINE_TYPE = 'B'
              AND trunc(decode('A', 'A', RLA.CREATION_DATE, RLA.LINE_DATE)) BETWEEN TO_DATE('01/01/2018', 'DD/MM/YYYY') AND trunc(SYSDATE)                 
                     
              AND (  EXISTS (SELECT 'X'        -- Le compte bancaire appartient à une société gérées par les CSP
                           FROM FND_FLEX_VALUES_VL  FFV,
                                FND_FLEX_VALUE_SETS FFVS
                          WHERE FFV.FLEX_VALUE_SET_ID = FFVS.FLEX_VALUE_SET_ID
                            AND FFVS.FLEX_VALUE_SET_NAME = 'DAOPCCF_STE'
                            AND FFV.FLEX_VALUE = gcc.segment1
                            AND FFV.ENABLED_FLAG = 'Y'
                            AND (trunc(SYSDATE) between trunc(nvl(FFV.START_DATE_ACTIVE, SYSDATE)) AND trunc(nvl(FFV.END_DATE_ACTIVE, SYSDATE)))
                            AND FFV.ATTRIBUTE16 = 'OUI')
                    AND EXISTS (SELECT 'X'        -- le transaction_code appartient à la liste autorisée pour les CSP (RG 3)
                           FROM FND_FLEX_VALUES_VL  FFV,
                                FND_FLEX_VALUE_SETS FFVS
                          WHERE FFV.FLEX_VALUE_SET_ID = FFVS.FLEX_VALUE_SET_ID
                            AND FFVS.FLEX_VALUE_SET_NAME = 'DKA_COI_CSP'
                            AND FFV.ENABLED_FLAG = 'Y'
                            AND (trunc(SYSDATE) between trunc(nvl(FFV.START_DATE_ACTIVE, SYSDATE)) AND trunc(nvl(FFV.END_DATE_ACTIVE, SYSDATE)))
                            AND FFV.FLEX_VALUE = RLA.BANK_TRANSACTION_CODE))
AND RLA.MATCHING_STATUS = 'N'
AND GCC.SEGMENT1 = '0597' /* FILTRE SOCIETE 0597 */