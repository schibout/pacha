with solde_fournisseur as (SELECT SUM (APPSA2.AMOUNT_REMAINING) solde, vendor_id FROM  AP_PAYMENT_SCHEDULES_ALL APPSA2 , ap_invoices_all api2
where APPSA2.AMOUNT_REMAINING <> 0 and APPSA2.INVOICE_ID =api2.invoice_id
group by vendor_id)
SELECT DISTINCT 
API.INVOICE_ID,
api.source,
api.folio,
SUBSTR(UO.NAME,1,3),
SUBSTR(UO.NAME,4,4),
GLL.NAME,
API.PAYMENT_METHOD_CODE,
API.INVOICE_NUM,
replace(API.DESCRIPTION,';',' '),
API.DOC_SEQUENCE_VALUE,
API.INVOICE_TYPE_LOOKUP_CODE,
API.ATTRIBUTE13,
APS.VENDOR_NAME,
APS.SEGMENT1,
APSS.VENDOR_SITE_CODE,
IEPA.DEFAULT_PAYMENT_METHOD_CODE,
apss.pay_site_flag,
to_char(API.INVOICE_DATE, 'DD/MM/YYYY'),
to_char(api.DUE_DATE,'DD/MM/YYYY'),
api.payment_priority,
to_char(API.CREATION_DATE,'DD/MM/YYYY HH24:MI:SS'),
FU.USER_NAME,
PAPF.FULL_NAME,
API.WFAPPROVAL_STATUS,
api.attribute3,
(SELECT (COUNT(HOLD_ID)) FROM AP_HOLDS_ALL WHERE INVOICE_ID = API.INVOICE_ID  AND RELEASE_REASON IS NULL),
CASE WHEN EXISTS (SELECT 'X' FROM AP_HOLDS_ALL WHERE INVOICE_ID = API.INVOICE_ID AND HOLD_LOOKUP_CODE LIKE '%litige%' AND RELEASE_REASON IS NULL)THEN 'OUI' ELSE 'NON' END,
CASE WHEN EXISTS (SELECT 'X' FROM fnd_attached_documents fad WHERE fad.pk1_value = TO_CHAR(API.INVOICE_ID) AND fad.entity_name = 'AP_INVOICES') THEN 'OUI' ELSE 'NON' END,
api.HOLD_FLAG,
API.INVOICE_AMOUNT,
(select sum(APID1.amount) from AP_INVOICE_DISTRIBUTIONS_ALL APID1 where api.invoice_id = APID1.invoice_id),
api.amount_paid,
api.amount_remaining,
(select solde from solde_fournisseur a where a.vendor_id = api.vendor_id),
API.PAY_GROUP_LOOKUP_CODE,
CASE  WHEN EXISTS (SELECT 'X' FROM AP_INVOICE_DISTRIBUTIONS_ALL APID WHERE API.INVOICE_ID = APID.INVOICE_ID AND APID.POSTED_FLAG ='N') THEN 'NON-COMPTABILISEE' 
WHEN NOT EXISTS (SELECT 'X'FROM AP_INVOICE_DISTRIBUTIONS_ALL APID WHERE API.INVOICE_ID = APID.INVOICE_ID AND APID.POSTED_FLAG ='N')THEN 'COMPTABILISEE' END,
GCC.SEGMENT3,
GCC.SEGMENT5,
ieba.bank_account_name,
ieba.bank_account_num,
ieba.iban,
api.HOLD_LOOKUP_CODE,
case when api.HOLD_LOOKUP_CODE <> api.HOLD_REASON then api.HOLD_REASON else substr (aipha.approver_comments, 1,550) end ,
to_char(api.HOLD_DATE,'DD/MM/YYYY'),
fu2.USER_NAME,
fu2.description,
api.attribute7 Type_PNC,
api.attribute8 Date_deblocage_PNC,
api.attribute9 Poseur_Litige,
chr(13)
FROM

(select API.INVOICE_ID,
api.source,
api.attribute9 folio,
API.INVOICE_NUM,
API.DESCRIPTION,
API.DOC_SEQUENCE_VALUE,
API.INVOICE_TYPE_LOOKUP_CODE,
API.ATTRIBUTE13,
API.INVOICE_DATE,
APPSA.DUE_DATE,
appsa.payment_priority,
to_char(API.CREATION_DATE,'DD/MM/YYYY HH24:MI:SS'),
API.WFAPPROVAL_STATUS,
api.attribute3,
api.invoice_amount,
API.PAY_GROUP_LOOKUP_CODE,
api.amount_paid,
api.vendor_id,
api.vendor_site_id,
api.org_id,
api.set_of_books_id,
api.ACCTS_PAY_CODE_COMBINATION_ID,
api.CREATED_BY,
api.EXTERNAL_BANK_ACCOUNT_ID,
aha.held_by,
aha.attribute7,
aha.attribute8,
aha.attribute9,
aha.hold_date,
aha.hold_reason,
aha.hold_lookup_code,
appsa.amount_remaining,
api.creation_date,
APPSA.HOLD_FLAG,
appsa.payment_method_code
from AP_INVOICES_ALL API 
JOIN AP_PAYMENT_SCHEDULES_ALL APPSA ON API.INVOICE_ID = APPSA.INVOICE_ID and APPSA.AMOUNT_REMAINING <> 0 
join ap_holds_all aha on aha.invoice_id = api.invoice_id and aha.RELEASE_REASON is null and aha.hold_lookup_code like '%itige%') api
JOIN AP_SUPPLIERS APS ON API.VENDOR_ID = APS.VENDOR_ID 
JOIN AP_SUPPLIER_SITES_ALL APSS ON API.VENDOR_SITE_ID = APSS.VENDOR_SITE_ID
JOIN HR_ORGANIZATION_UNITS UO ON API.ORG_ID = UO.ORGANIZATION_ID 
JOIN GL_LEDGERS GLL ON API.SET_OF_BOOKS_ID = GLL.LEDGER_ID 
JOIN GL_CODE_COMBINATIONS GCC ON API.ACCTS_PAY_CODE_COMBINATION_ID = GCC.CODE_COMBINATION_ID 
  AND GCC.SEGMENT1 = '0597' /* FILTRE SOCIETE 0597 */
JOIN IBY.IBY_EXTERNAL_PAYEES_ALL IEPA ON IEPA.SUPPLIER_SITE_ID  = API.VENDOR_SITE_ID 
JOIN APPS.FND_USER FU ON FU.USER_ID = API.CREATED_BY 
left join iby_ext_bank_accounts ieba on api.external_bank_account_id = ieba.ext_bank_account_id
LEFT JOIN APPS.PER_ALL_PEOPLE_F PAPF ON PAPF.PERSON_ID = FU.EMPLOYEE_ID 

join fnd_user fu2 on fu2.user_id = api.HELD_BY 
left outer join AP_INV_APRVL_HIST_ALL aipha on aipha.invoice_id = api.invoice_id and aipha.response = 'DKA_REFUSE_IVALUA' 
WHERE 1=1  
ORDER BY 1