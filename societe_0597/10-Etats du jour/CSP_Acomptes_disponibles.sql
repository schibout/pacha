    select REGION AS REGION,
    CODE_SOCIETE AS CODE_SOCIETE,
    SOCIETE AS SOCIETE,
    FOURNISSEUR AS FOURNISSEUR,
    CODE_FOURNISSEUR AS CODE_FOURNISSEUR,
    CODE_SITE AS CODE_SITE,
    NUMERO_FACTURE AS NUMERO_FACTURE,
    TYPE_FACTURE AS TYPE_FACTURE,
    DATE_CREATION AS DATE_CREATION,
    DATE_FACTURE AS DATE_FACTURE,
    MONTANT_ACOMPTE AS MONTANT_ACOMPTE,
    MONTANT_RAPPROCHÉ AS MONTANT_RAPPROCHÉ,
    MONTANT_DISPONIBLE
 AS MONTANT_DISPONIBLE
from (SELECT DISTINCT

                 SUBSTR (UO.NAME, 1, 3)
                     AS REGION,
                 SUBSTR (UO.NAME, 4, 4)
                     AS CODE_SOCIETE,
                 GLL.NAME
                     AS SOCIETE,

                      APS.VENDOR_NAME
                     AS FOURNISSEUR,
                 APS.SEGMENT1
                     AS CODE_FOURNISSEUR,
                 APSS.VENDOR_SITE_CODE
                     AS CODE_SITE, 
                 API.INVOICE_NUM
                     AS NUMERO_FACTURE,

                 API.INVOICE_TYPE_LOOKUP_CODE
                     AS TYPE_FACTURE,
         api.creation_date DATE_CREATION,
         API.INVOICE_DATE DATE_FACTURE,
         API.INVOICE_AMOUNT MONTANT_ACOMPTE,
         nvl((select sum(amount) from ap_invoice_lines_all aida where prepay_invoice_id = api.invoice_id),0) Montant_Rapproché,
         API.INVOICE_AMOUNT +  nvl((select sum(amount) from ap_invoice_lines_all aida where prepay_invoice_id = api.invoice_id),0) MONTANT_DISPONIBLE
            FROM AP_INVOICES_ALL API
               JOIN AP_PAYMENT_SCHEDULES_ALL APPSA
                     ON     API.INVOICE_ID = APPSA.INVOICE_ID 
                        AND APPSA.AMOUNT_REMAINING= 0 and   API.INVOICE_TYPE_LOOKUP_CODE = 'PREPAYMENT'
                        and  AP_INVOICES_PKG.GET_APPROVAL_STATUS (API.INVOICE_ID,
                                            API.INVOICE_AMOUNT,
                                            API.PAYMENT_STATUS_FLAG,
                                            API.INVOICE_TYPE_LOOKUP_CODE) ='AVAILABLE' 
                 JOIN AP_SUPPLIERS APS ON API.VENDOR_ID = APS.VENDOR_ID
                 JOIN AP_SUPPLIER_SITES_ALL APSS
                     ON API.VENDOR_SITE_ID = APSS.VENDOR_SITE_ID
                 JOIN HR_ORGANIZATION_UNITS UO
                     ON API.ORG_ID = UO.ORGANIZATION_ID
                 JOIN GL_LEDGERS GLL ON API.SET_OF_BOOKS_ID = GLL.LEDGER_ID


           WHERE     1 = 1
                 AND EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = api.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */


        ORDER BY REGION,
                 SOCIETE,
                 CODE_FOURNISSEUR,
                 NUMERO_FACTURE)