    select t1.name AS NAME,
    
t1.INVOICE_ID AS INVOICE_ID,
    
t1.invoice_num AS NUMERO_FACTURE,
    
t1.invoice_type_lookup_code AS TYPE_PIECE,
    
t1.invoice_amount AS INVOICE_AMOUNT,
    
t1.source AS SOURCE,
    
t1.attribute9 AS ATTRIBUTE9,
    
to_char(t1.due_date, 'DD/MM/YYYY') AS DATE_ECHEANCE,
    
t1.payment_priority AS PRIORITE,
    
t1.payment_num AS LIGNE_ECHEANCE,
    
t1.amount_remaining AS RESTE_DU,
    
t1.payment_method_code AS MODE_REGLEMENT_ECHEANCIER,
    
t1.IBAN AS NOM_CPTE_BANCAIRE_ECHEANCIER,
    
t1.segment1 AS NUMERO_FOURNISSEUR,
    
t1.vendor_name AS NOM_FOURNISSEUR,
    
t1.vendor_site_code AS VENDOR_SITE_CODE,
    
t1.PMT AS MODE_REGLEMENT_SITE,
    
t1.BLOCAGE_TTES_FACTURES_FRS_ENTETE AS BLOCAGE_TTES_FACTURES_FRS_ENTETE,
    
t1.BLOCAGE_FACTURES_NON_RAPPROCHES_FRS_ENTETE AS BLOCAGE_FACTURES_NON_RAPPROCHES_FRS_ENTETE,
    
t1.BLOCAGE_FACTURES_NON_VALIDES_FRS_ENTETE AS BLOCAGE_FACTURES_NON_VALIDES_FRS_ENTETE,
    
t1.MOTIF_BLOCAGE_FRS_ENTETE AS MOTIF_BLOCAGE_FRS_ENTETE,
    
t1.BLOCAGE_TTES_FACTURES_FRS_SITE AS BLOCAGE_TTES_FACTURES_FRS_SITE,
    
t1.BLOCAGE_FACTURES_NON_RAPPROCHES_FRS_SITE AS BLOCAGE_FACTURES_NON_RAPPROCHES_FRS_SITE,
    
t1.BLOCAGE_FACTURES_NON_VALIDES_FRS_SITE AS BLOCAGE_FACTURES_NON_VALIDES_FRS_SITE,
    
t1.MOTIF_BLOCAGE_FRS_SITE AS MOTIF_BLOCAGE_FRS_SITE,
    
to_char((select max(aha.last_update_date) from ap_holds_all aha where aha.invoice_id = t1.invoice_id),'DD/MM/YYYY HH24:MI:SS')
 AS DATE_DERNIER_DEBLOCAGE
from(select houa.name,  api.INVOICE_ID, api.invoice_num , api.invoice_type_lookup_code, api.invoice_amount ,
api.source , api.attribute9 , appsa.due_date , appsa.payment_priority , appsa.payment_num , appsa.amount_remaining , 
appsa.payment_method_code , IEBA2.IBAN , asp.segment1 , Asp.vendor_name,apsa.vendor_site_code ,
DECODE (PMT_MTHDS.PAYMENT_METHOD_CODE,'WIRE', 'PRELEVEMENT','EFT', 'VIREMENT ELECTRONIQUE','CHECK', 'CHEQUES',
'OUTSOURCED_CHECK', 'CHEQUE EXTERNALISE','NULL') PMT,
pv.HOLD_ALL_PAYMENTS_FLAG BLOCAGE_TTES_FACTURES_FRS_ENTETE,
pv.HOLD_UNMATCHED_INVOICES_FLAG BLOCAGE_FACTURES_NON_RAPPROCHES_FRS_ENTETE,
pv.HOLD_FUTURE_PAYMENTS_FLAG BLOCAGE_FACTURES_NON_VALIDES_FRS_ENTETE,
pv.HOLD_REASON MOTIF_BLOCAGE_FRS_ENTETE,                         
apsa.HOLD_ALL_PAYMENTS_FLAG BLOCAGE_TTES_FACTURES_FRS_SITE,
apsa.HOLD_UNMATCHED_INVOICES_FLAG BLOCAGE_FACTURES_NON_RAPPROCHES_FRS_SITE,
apsa.HOLD_FUTURE_PAYMENTS_FLAG BLOCAGE_FACTURES_NON_VALIDES_FRS_SITE,
apsa.HOLD_REASON MOTIF_BLOCAGE_FRS_SITE
FROM AP_INVOICES_ALL API ,  AP_PAYMENT_SCHEDULES_ALL APPSA , hr_all_organization_units houa, ap_suppliers asp,ap_supplier_sites_all apsa,  IBY_EXT_BANK_ACCOUNTS IEBA2, IBY.IBY_EXTERNAL_PAYEES_ALL IEPA 
,APPS.IBY_EXT_PARTY_PMT_MTHDS PMT_MTHDS,po_vendors pv 
where appsa.payment_method_code ='EFT' 
      and api.wfapproval_status ='WFAPPROVED'
      and IEPA.SUPPLIER_SITE_ID = API.VENDOR_SITE_ID
      and asp.vendor_id = apsa.vendor_id
      and apsa.VENDOR_ID = pv.vendor_id --BNZ
     and PMT_MTHDS.EXT_PMT_PARTY_ID = IEPA.EXT_PAYEE_ID
      and asp.vendor_id = api.vendor_id
      and apsa.vendor_site_id = api.vendor_site_id
      and houa.organization_id = api.org_id
      and APPSA.EXTERNAL_BANK_ACCOUNT_ID = IEBA2.EXT_BANK_ACCOUNT_ID
      and API.PAY_GROUP_LOOKUP_CODE in ('TIERS', 'GROUPEHORSDKA')
      and EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = api.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
      and NOT EXISTS (SELECT 'X'
                      FROM AP_HOLDS_ALL
                      WHERE INVOICE_ID = API.INVOICE_ID 
                      AND RELEASE_REASON IS NULL)  
    and APPSA.HOLD_FLAG <> 'Y'
    and  0<(SELECT SUM (APPSA2.AMOUNT_REMAINING)
                    FROM AP_PAYMENT_SCHEDULES_ALL APPSA2
                   WHERE     1 = 1
                         AND APPSA2.INVOICE_ID IN
                                 (SELECT INVOICE_ID
                                    FROM AP_INVOICES_ALL API2
                                   WHERE     API.VENDOR_ID = API2.VENDOR_ID
                                         AND API.ORG_ID = API2.ORG_ID
                                         AND API.VENDOR_SITE_ID =
                                             API2.VENDOR_SITE_ID))
      and   api.INVOICE_ID = APPSA.INVOICE_ID
      AND  APPSA.AMOUNT_REMAINING <> 0 
      and  appsa.due_date   < sysdate +3 
      and    NVL (PMT_MTHDS.PRIMARY_FLAG, 'Y') = 'Y'
      AND NVL (PMT_MTHDS.INACTIVE_DATE, SYSDATE + 1) > SYSDATE) t1