/* Contr�les sites fournisseurs
    01_TYPE_ET_COMPTE_COLLECTIF_INCOHERENTS
    02_TYPE_ET_COMPTE_ACOMPTE_INCOHERENTS
    03_CODE_SITE_ET_SEGMENT_REGION_INCOHERENTS
    04_CODE_PARTENAIRE_ET_SEGMENT5_INCOHERENTS
    05_CODE_SITE_ET_CLASSE_RGLT_INCOHERENTS (11i d�sactiv�)
    06_RGLT_VIREMENT_ET_PAS_DE_DOMICILIATION (� porter R12)
    07_FOURN_COMBUST_TVA_INTRA_ET_PAS_CALCUL_LIGNE (11i d�sactiv�)
    08_SITE_DAS2_ET_FOURN_PAS_DAS2
    09_TYPE_FOURN_ET_CLASSE_RGLT_INCOHERENTS
    10_CONDITION_DE_PAIEMENT_>60J_ET PAYS_FR
    11_FOURN_UE_ET_INTRACOM_FR (Ctrl HZ_PARTIES)
    12_FOURN_UE_ET_PAS_DE_TVA_INTRACOM (Ctrl HZ_PARTIES)
    13_SIRET_NON_VALIDE
    14_CODE_SITE_NON_VALIDE (11i d�sactiv�)
    15_FOURN_UE_ET_PAS_DE_NUM_INTRACOM (Ctrl HZ_PARTIES)
    16_FOURN_UE_ET_PAYS_INTRACOM_DIVERGEANT (Ctrl HZ_PARTIES)
    17_FOURN_BE_ET_INTRACOM_FAUX (Ctrl HZ_PARTIES)
    18_COMM_FAX_NON_VALIDE (d�sactiv�)
    19_COMM_MAIL_NON_VALIDE
    20_MAIL_AVIS_VIRT_NON_VALIDE
    21_SITE_ACHAT_SANS_MODE_COMM
    22_LIGNE_ADRESSE1_VIDE (projet Helios d�sactiv�)
    23_SITE_FACTOR_ET_LIGNE_ADRESSE2_VIDE (projet Helios d�sactiv�)
    24_FORMAT_INTRACOM_FAUX (Ctrl HZ_PARTIES)
    25_PAYS_INTRACOM_FAUX (Ctrl HZ_PARTIES)
    26 FORMAT_SIRET_NON_VALIDE
    */
/* 01 Sites fournisseurs Type fournisseur et compte collectif incoh�rent */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
	   ,'01_TYPE_ET_COMPTE_COLLECTIF_INCOHERENTS' "Erreur"
       ,'Oui' "A corriger"
	   ,PV.SEGMENT1 "Num Fourn" 
       ,PV.VENDOR_NAME "Nom Fourn"
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS) "Statut Partie"
       ,PV.END_DATE_ACTIVE "Fin Fourn"
	   ,PVSA.VENDOR_SITE_CODE "Code Site"
       ,PVSA.PAY_SITE_FLAG "Site Pmt."
       ,PVSA.PURCHASING_SITE_FLAG "Site Ach."
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS) "Statut Site Partie"
       ,PVSA.INACTIVE_DATE "Fin site"
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null) "Type Fourn"
	   ,'Cpt local : '||GCC.SEGMENT3||' Cpt groupe : '||GCC.SEGMENT4 "Valeur"
	   ,FU.USER_NAME "Cr�er Par"
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION) "Nom Cr�ation"
       ,PVSA.CREATION_DATE "Cr�er le"
       ,FU1.USER_NAME "Modif par"
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION) "Nom Modif"
       ,PVSA.LAST_UPDATE_DATE "Date M�J"
from APPS.AP_SUPPLIER_SITES_ALL PVSA 
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID = PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join GL.GL_CODE_COMBINATIONS GCC on GCC.CODE_COMBINATION_ID = PVSA.ACCTS_PAY_CODE_COMBINATION_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID= PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and ((PV.VENDOR_TYPE_LOOKUP_CODE = 'EMPLOYEE' and GCC.SEGMENT3 <> '425550' and GCC.SEGMENT4 <> '14300')
   or (PV.VENDOR_TYPE_LOOKUP_CODE in ('EXTERNAL  PARTNER','PARTENAIRE') and GCC.SEGMENT3 <> '401050' and GCC.SEGMENT4 <> '14300')
   or (PV.VENDOR_TYPE_LOOKUP_CODE in ('VENDOR','FACTOR') and PV.MINORITY_GROUP_LOOKUP_CODE not like 'APPRENTIS' and GCC.SEGMENT3 <> '401100' and GCC.SEGMENT4 <> '14300')
   or (PV.VENDOR_TYPE_LOOKUP_CODE = 'VENDOR' and PV.MINORITY_GROUP_LOOKUP_CODE like 'APPRENTIS' and GCC.SEGMENT3 <> '425550' and GCC.SEGMENT4 <> '14300'))
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 02 Sites fournisseurs Type fournisseur et compte d'acompte incoh�rent */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'02_TYPE_ET_COMPTE_ACOMPTE_INCOHERENTS' 
       ,'Oui'
       ,PV.SEGMENT1 
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,'Cpt local : '||GCC.SEGMENT3 
	   ,FU.USER_NAME
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA 
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID=PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join GL.GL_CODE_COMBINATIONS GCC on GCC.CODE_COMBINATION_ID=PVSA.PREPAY_CODE_COMBINATION_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID=PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and ((PV.VENDOR_TYPE_LOOKUP_CODE = 'EMPLOYEE' and GCC.SEGMENT3 <> '425503')
   or (PV.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE' and PV.MINORITY_GROUP_LOOKUP_CODE not like 'APPRENTIS' and GCC.SEGMENT3 <> '409100')
   or (PV.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE' and PV.MINORITY_GROUP_LOOKUP_CODE like 'APPRENTIS' and GCC.SEGMENT3 <> '425503'))
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 03 code UO et r�gion incoh�rent */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'03_REGION_UO_ET_SEGMENT_REGION_INCOHERENTS' 
       ,'Oui'
       ,PV.SEGMENT1 
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,'Cl� Fourn : '||GCC.SEGMENT2||' Cl� Acompte : '||GCC1.SEGMENT2 
	   ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA  
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID=PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join GL.GL_CODE_COMBINATIONS GCC on GCC.CODE_COMBINATION_ID=PVSA.ACCTS_PAY_CODE_COMBINATION_ID
       inner join GL.GL_CODE_COMBINATIONS GCC1 on GCC1.CODE_COMBINATION_ID=PVSA.FUTURE_DATED_PAYMENT_CCID
       inner join APPLSYS.FND_USER FU on FU.USER_ID=PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and (substr(HAOU.NAME,1,3) <>  GCC.SEGMENT2
   or substr(HAOU.NAME,1,3) <>  GCC1.SEGMENT2)
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 04 code partenaire et segment5 incoh�rent */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'04_CODE_PARTENAIRE_ET_SEGMENT5_INCOHERENTS' 
       ,'Oui'
       ,PV.SEGMENT1 
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,'Fiche : '||PV.ATTRIBUTE2||' Compte : '||GCC1.SEGMENT5||' Acompte : '||GCC2.SEGMENT5 
	   ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID = PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join GL.GL_CODE_COMBINATIONS GCC1 on GCC1.CODE_COMBINATION_ID = PVSA.ACCTS_PAY_CODE_COMBINATION_ID
       inner join GL.GL_CODE_COMBINATIONS GCC2 on GCC2.CODE_COMBINATION_ID = PVSA.PREPAY_CODE_COMBINATION_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID = PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
    and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
   and ( decode(PV.ATTRIBUTE2,'0000','0',PV.ATTRIBUTE2) <> substr(GCC1.SEGMENT5,4,4) or decode(PV.ATTRIBUTE2,'0000','0',PV.ATTRIBUTE2) <> substr(GCC2.SEGMENT5,4,4) )
--    and ( PV.ATTRIBUTE2 <> GCC1.SEGMENT5 or PV.ATTRIBUTE2 <> GCC2.SEGMENT5 )
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 08 d�claration DAS2 et pas en-t�te pas DAS2 incoh�rent */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'08_SITE_DAS2_ET_FOURN_PAS_DAS2' 
       ,''
	   ,PV.SEGMENT1 NUM 
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,'' 
	   ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID = PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID = PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and PVSA.TAX_REPORTING_SITE_FLAG = 'Y'
  and PV.FEDERAL_REPORTABLE_FLAG <>'Y'
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 09 type fournisseur et classe r�glement incoh�rent */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'09_TYPE_FOURN_ET_CLASSE_RGLT_INCOHERENTS' 
       ,'Oui'
       ,PV.SEGMENT1 NUM
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,PVSA.PAY_GROUP_LOOKUP_CODE 
	   ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID = PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID = PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and ((PV.VENDOR_TYPE_LOOKUP_CODE = 'EMPLOYEE' and PVSA.PAY_GROUP_LOOKUP_CODE <> 'EMPLOYE')
   or (PV.VENDOR_TYPE_LOOKUP_CODE = 'PARTENAIRE' and PVSA.PAY_GROUP_LOOKUP_CODE <> 'GROUPEDKA')
   or (PV.VENDOR_TYPE_LOOKUP_CODE = 'EXTERNAL  PARTNER' and PVSA.PAY_GROUP_LOOKUP_CODE <> 'GROUPEHORSDKA')
   or (PV.VENDOR_TYPE_LOOKUP_CODE in ('VENDOR','FACTOR') and PV.MINORITY_GROUP_LOOKUP_CODE not like 'APPRENTIS' and PVSA.PAY_GROUP_LOOKUP_CODE <> 'TIERS')
   or (PV.VENDOR_TYPE_LOOKUP_CODE = 'VENDOR' and PV.MINORITY_GROUP_LOOKUP_CODE like 'APPRENTIS' and PVSA.PAY_GROUP_LOOKUP_CODE <> 'EMPLOYE'))
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 10 Condition de paiement */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'10_CONDITION_DE_PAIEMENT_>60J_ET PAYS_FR' 
       ,'Oui'
       ,PV.SEGMENT1 NUM
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,ATT.NAME
       ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA 
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID = PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join AP.AP_TERMS_TL ATT on ATT.TERM_ID = PVSA.TERMS_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID = PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where PVSA.COUNTRY = 'FR'
  and (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and PVSA.TERMS_ID IN (10005, 10006, 10008, 10009)
  and ATT.LANGUAGE = 'F'
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 13 SIRET non valide */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'13_SIRET_NON_VALIDE'
       ,''
       ,PV.SEGMENT1  
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
        ,PV.NUM_1099||' '||PVSA.ATTRIBUTE1||' Ctrl : '||(to_number(substr(PV.NUM_1099,2,1))+to_number(substr(PV.NUM_1099,4,1))+to_number(substr(PV.NUM_1099,6,1))+to_number(substr(PV.NUM_1099,8,1))
        +substr((to_number(substr(PV.NUM_1099,1,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,1,1))*2),2,1),0)+substr((to_number(substr(PV.NUM_1099,3,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,3,1))*2),2,1),0)+substr((to_number(substr(PV.NUM_1099,5,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,5,1))*2),2,1),0)+substr((to_number(substr(PV.NUM_1099,7,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,7,1))*2),2,1),0)+substr((to_number(substr(PV.NUM_1099,9,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,9,1))*2),2,1),0)
        +to_number(substr(PVSA.ATTRIBUTE1,1,1))+to_number(substr(PVSA.ATTRIBUTE1,3,1))+to_number(substr(PVSA.ATTRIBUTE1,5,1))
        +substr((to_number(substr(PVSA.ATTRIBUTE1,2,1))*2),1,1)+nvl(substr((to_number(substr(PVSA.ATTRIBUTE1,2,1))*2),2,1),0)+substr((to_number(substr(PVSA.ATTRIBUTE1,4,1))*2),1,1)+nvl(substr((to_number(substr(PVSA.ATTRIBUTE1,4,1))*2),2,1),0))
       ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA
       inner join AP.AP_SUPPLIERS PV on PVSA.VENDOR_ID = PV.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID = PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where length(PV.NUM_1099)=9
  and LENGTH(TRIM(TRANSLATE(PV.NUM_1099, ' +-.0123456789',' ')))=0
  and length(PVSA.ATTRIBUTE1) = 5
  and LENGTH(TRIM(TRANSLATE(PVSA.ATTRIBUTE1, ' +-.0123456789',' ')))=0
  and mod(to_number(substr(PV.NUM_1099,2,1))+to_number(substr(PV.NUM_1099,4,1))+to_number(substr(PV.NUM_1099,6,1))+to_number(substr(PV.NUM_1099,8,1))
    +substr((to_number(substr(PV.NUM_1099,1,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,1,1))*2),2,1),0)+substr((to_number(substr(PV.NUM_1099,3,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,3,1))*2),2,1),0)+substr((to_number(substr(PV.NUM_1099,5,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,5,1))*2),2,1),0)+substr((to_number(substr(PV.NUM_1099,7,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,7,1))*2),2,1),0)+substr((to_number(substr(PV.NUM_1099,9,1))*2),1,1)+nvl(substr((to_number(substr(PV.NUM_1099,9,1))*2),2,1),0)
    +to_number(substr(PVSA.ATTRIBUTE1,1,1))+to_number(substr(PVSA.ATTRIBUTE1,3,1))+to_number(substr(PVSA.ATTRIBUTE1,5,1))
    +substr((to_number(substr(PVSA.ATTRIBUTE1,2,1))*2),1,1)+nvl(substr((to_number(substr(PVSA.ATTRIBUTE1,2,1))*2),2,1),0)+substr((to_number(substr(PVSA.ATTRIBUTE1,4,1))*2),1,1)+nvl(substr((to_number(substr(PVSA.ATTRIBUTE1,4,1))*2),2,1),0),10) <> 0
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 19 Mode communication MAIL non valide */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'19_COMM_MAIL_NON_VALIDE' 
       ,'Oui'
       ,PV.SEGMENT1 
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,'Mode Com.: '||decode(PVSA.SUPPLIER_NOTIF_METHOD,'FAX','Fax','EMAIL','Mail','PRINT','Papier',null,' ' )||' | Mail : '||PVSA.EMAIL_ADDRESS||' - Fax : '||PVSA.FAX_AREA_CODE||' '||PVSA.FAX 
       ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA 
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID=PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID=PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where PV.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
  and PVSA.SUPPLIER_NOTIF_METHOD = 'EMAIL'
  and ((PVSA.EMAIL_ADDRESS is null or INSTR(PVSA.EMAIL_ADDRESS,'@',1,1) < 2)
   or  (NOT REGEXP_LIKE (PVSA.EMAIL_ADDRESS,'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,4}$')))
  and PVSA.PURCHASING_SITE_FLAG = 'Y'
  and (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 20 Mail avis Virement non valide */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'20_MAIL_AVIS_VIRT_NON_VALIDE' 
       ,'Oui'
       ,PV.SEGMENT1 
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,PVSA.REMITTANCE_EMAIL 
       ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA 
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID=PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID=PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where PV.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
  and PVSA.PAYMENT_METHOD_LOOKUP_CODE = 'EFT'
  and ((PVSA.REMITTANCE_EMAIL is null or INSTR(PVSA.REMITTANCE_EMAIL,'@',1,1) < 2)
   or  (NOT REGEXP_LIKE (PVSA.REMITTANCE_EMAIL,'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,4}$')))
  and PVSA.PAY_SITE_FLAG = 'Y'
  and (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 21 Site Achat sans mode de communication  */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'21_SITE_ACHAT_SANS_MODE_COMM' 
       ,'Oui'
       ,PV.SEGMENT1 
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
       ,'Mode Com.:       |'||decode(PVSA.SUPPLIER_NOTIF_METHOD,'FAX','Fax','EMAIL','Mail','PRINT','Papier',null)||' Fax : '||PVSA.FAX_AREA_CODE||' '||PVSA.FAX||' - Mail : '||PVSA.EMAIL_ADDRESS
       ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA 
       inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID=PVSA.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID=PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID=PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
where PV.VENDOR_TYPE_LOOKUP_CODE <> 'EMPLOYEE'
  and PVSA.SUPPLIER_NOTIF_METHOD is null
  and PVSA.PURCHASING_SITE_FLAG = 'Y'
  and (PVSA.INACTIVE_DATE > sysdate or PVSA.INACTIVE_DATE is null)
  and (PV.END_DATE_ACTIVE > sysdate or PV.END_DATE_ACTIVE is null)
  and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
union all
/* 26 Format SIRET non valide */
select substr(HAOU.NAME,1,3) "R�gion"
       ,substr(HAOU.NAME,4,4) "St�"
       ,'26_FORMAT_SIRET_NON_VALIDE'
       ,''
       ,PV.SEGMENT1  
       ,PV.VENDOR_NAME 
       ,decode(HP.STATUS,'A','Actif','I','Inactif',HP.STATUS)
       ,PV.END_DATE_ACTIVE 
       ,PVSA.VENDOR_SITE_CODE 
       ,PVSA.PAY_SITE_FLAG 
       ,PVSA.PURCHASING_SITE_FLAG 
       ,decode(HPS.STATUS,'A','Actif','I','Inactif',HPS.STATUS)
       ,PVSA.INACTIVE_DATE 
       ,decode(PV.VENDOR_TYPE_LOOKUP_CODE,'VENDOR','Fournisseur','PARTENAIRE','Fournisseur Groupe','EMPLOYEE','Employ�',Null)||decode(PV.MINORITY_GROUP_LOOKUP_CODE,'ESAT',' - ESAT','APPRENTIS',' - APPRENTIS',null)
        ,PVSA.ATTRIBUTE1
        ,FU.USER_NAME 
       ,decode (FU.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU.DESCRIPTION)
       ,PVSA.CREATION_DATE
       ,FU1.USER_NAME
       ,decode (FU1.USER_NAME,'ANONYMOUS','Anonyme','EXPLOITATION','Exploitation',FU1.DESCRIPTION)
       ,PVSA.LAST_UPDATE_DATE 
from APPS.AP_SUPPLIER_SITES_ALL PVSA
       inner join AP.AP_SUPPLIERS PV on PVSA.VENDOR_ID = PV.VENDOR_ID
       inner join AR.HZ_PARTY_SITES HPS on HPS.PARTY_SITE_ID = PVSA.PARTY_SITE_ID
       inner join AR.HZ_PARTIES HP on HP.PARTY_ID = PV.PARTY_ID
       inner join APPLSYS.FND_USER FU on FU.USER_ID = PVSA.CREATED_BY
       inner join APPLSYS.FND_USER FU1 on FU1.USER_ID = PVSA.LAST_UPDATED_BY
       inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = PVSA.ORG_ID
       and exists (select null from GL.GL_CODE_COMBINATIONS G0597 where G0597.CODE_COMBINATION_ID = nvl(PVSA.ACCTS_PAY_CODE_COMBINATION_ID, PVSA.PREPAY_CODE_COMBINATION_ID) and G0597.SEGMENT1 = '0597') /* FILTRE SOCIETE 0597 */
where length(PV.NUM_1099)=9
  and LENGTH(TRIM(TRANSLATE(PV.NUM_1099, ' +-.0123456789',' ')))<>0
  or length(PVSA.ATTRIBUTE1) <> 5
order by 3,5,2;  