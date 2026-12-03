select 'FACTURE SANS IMAGE' as CAS,
houa.name as NAME,
api.invoice_num as INVOICE_NUM,
api.invoice_id as INVOICE_ID,
asp.segment1 as NUMERO_FOURNISSEUR,
asp.vendor_name as NOM_FOURNISSEUR,
api.invoice_amount as MONTANT_TTC,
api.creation_date as CREATION_DATE,
api.source as SOURCE,
api.attribute9 as ATTRIBUTE9,
null   as DESCRIPTION_IMAGE,
(select FU.USER_NAME from FND_USER FU where FU.USER_ID = API.CREATED_BY and rownum =1) as UTILISATEUR_CREATION_FACTURE,
(select PAPF.FULL_NAME from APPS.PER_ALL_PEOPLE_F PAPF , FND_USER FU where     PAPF.PERSON_ID = FU.EMPLOYEE_ID and FU.USER_ID = API.CREATED_BY and rownum =1 AND PAPF.EFFECTIVE_START_DATE = (SELECT MAX (PAPF2.EFFECTIVE_START_DATE) FROM APPS.PER_ALL_PEOPLE_F PAPF2 WHERE PAPF2.PERSON_ID = PAPF.PERSON_ID))  as EMPLOYE_CREATION_FACTURE
from ap_invoices_all api,
APPS.hr_all_organization_units houa, ap_suppliers asp,
fnd_flex_value_sets ffvs,
fnd_flex_values ffvv,
fnd_flex_values_tl ffvt 
where asp.vendor_id = api.vendor_id and api.PAY_GROUP_LOOKUP_CODE <> 'EMPLOYE' and NOT EXISTS (SELECT 'X' FROM FND_ATTACHED_DOCUMENTS FAD WHERE     FAD.PK1_VALUE = TO_CHAR (API.INVOICE_ID) AND FAD.ENTITY_NAME = 'AP_INVOICES') and   api.source not in ('AMONTS', 'REFAC', 'SURTAXE','REPRISE') and api.INVOICE_TYPE_LOOKUP_CODE <> 'EXPENSE REPORT' and    houa.organization_id = api.org_id and nvl(api.amount_paid, 0) <> api.invoice_amount and ffvs.flex_value_set_id = ffvv.flex_value_set_id and ffvs.flex_value_set_name = 'DAOPCCF_STE' and ffvt.flex_value_id = ffvv.flex_value_id and ffvv.flex_value like '0%' and ffvt.language = 'F' and substr(houa.name, 4, 4) = ffvv.flex_value and ffvv.attribute16 = 'OUI' and EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = api.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */ 
UNION select 'FACTURE avec description erronée' as CAS,
houa.name as NAME,
api.invoice_num as INVOICE_NUM,
api.invoice_id as INVOICE_ID,
asp.segment1 as NUMERO_FOURNISSEUR,
asp.vendor_name as NOM_FOURNISSEUR,
api.invoice_amount as MONTANT_TTC,
api.creation_date as CREATION_DATE,
api.source as SOURCE,
api.attribute9 as ATTRIBUTE9,
FDT.DESCRIPTION as DESCRIPTION_IMAGE,
(select   FU.USER_NAME from FND_USER FU where FU.USER_ID = API.CREATED_BY and rownum =1) as UTILISATEUR_CREATION_FACTURE,
(select PAPF.FULL_NAME from APPS.PER_ALL_PEOPLE_F PAPF , FND_USER FU where PAPF.PERSON_ID = FU.EMPLOYEE_ID and FU.USER_ID = API.CREATED_BY and rownum =1 AND PAPF.EFFECTIVE_START_DATE = (SELECT MAX (PAPF2.EFFECTIVE_START_DATE) FROM APPS.PER_ALL_PEOPLE_F PAPF2 WHERE PAPF2.PERSON_ID = PAPF.PERSON_ID))  as EMPLOYE_CREATION_FACTURE
 from ap_invoices_all api, FND_ATTACHED_DOCUMENTS FAD, FND_DOCUMENTS_TL FDT, APPS.hr_all_organization_units houa,  ap_suppliers asp,      fnd_flex_value_sets ffvs, fnd_flex_values ffvv, fnd_flex_values_tl ffvt 
 WHERE  api.PAY_GROUP_LOOKUP_CODE <> 'EMPLOYE' and FAD.ENTITY_NAME = 'AP_INVOICES' AND FAD.PK1_VALUE = TO_CHAR (API.INVOICE_ID) AND FDT.LANGUAGE = 'F' and asp.vendor_id = api.vendor_id AND FDT.DOCUMENT_ID = FAD.DOCUMENT_ID and api.creation_date > TO_DATE('01/01/2023', 'DD/MM/YYYY') and api.source not in ('AMONTS', 'REFAC', 'SURTAXE') and api.INVOICE_TYPE_LOOKUP_CODE <> 'EXPENSE REPORT' and houa.organization_id = api.org_id and NOT EXISTS (SELECT 'X' FROM FND_ATTACHED_DOCUMENTS FAD, FND_DOCUMENTS_TL FDT WHERE     FAD.ENTITY_NAME = 'AP_INVOICES' AND FAD.PK1_VALUE = TO_CHAR (API.INVOICE_ID) AND FDT.LANGUAGE = 'F' AND FDT.DOCUMENT_ID = FAD.DOCUMENT_ID AND FDT.DESCRIPTION ='IMAGE FACTURE') AND  api.invoice_amount <> 0 and ffvs.flex_value_set_id = ffvv.flex_value_set_id and ffvs.flex_value_set_name = 'DAOPCCF_STE' and ffvt.flex_value_id = ffvv.flex_value_id and ffvv.flex_value like '0%' and ffvt.language = 'F' and substr(houa.name, 4, 4) = ffvv.flex_value and ffvv.attribute16 = 'OUI' and EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = api.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */