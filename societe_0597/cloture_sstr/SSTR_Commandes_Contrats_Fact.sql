/* Liste des commandes avec contrats et factures HELIOS */
with
INVOICE as (select AIA.INVOICE_ID,
                   1 INV_NUM, 
                   PHA1.SEGMENT1,
                   PHA1.REVISION_NUM,
                   PHA1.PO_HEADER_ID,
                   sum((decode(AIDA.POSTED_FLAG,'Y',1,0)) * AIDA.AMOUNT) POSTED_AMOUNT,
                   sum((decode(AIDA.POSTED_FLAG,'Y',0,1)) * AIDA.AMOUNT) UNPOSTED_AMOUNT
              from AP.AP_INVOICE_DISTRIBUTIONS_ALL AIDA 
                   inner join AP.AP_INVOICES_ALL AIA on AIA.INVOICE_ID = AIDA.INVOICE_ID
                   inner join PO.PO_DISTRIBUTIONS_ALL PDA1 on PDA1.PO_DISTRIBUTION_ID = AIDA.PO_DISTRIBUTION_ID
                   inner join PO.PO_HEADERS_ALL PHA1 on PHA1.PO_HEADER_ID = PDA1.PO_HEADER_ID
              where PHA1.SEGMENT1 like '%ST%'
                AND nvl(AIDA.LINE_TYPE_LOOKUP_CODE,'ITEM') NOT IN ('PREPAY','REC_TAX','NONREC_TAX')
              group by AIA.INVOICE_ID,
                       1,
                       PHA1.SEGMENT1,
                       PHA1.REVISION_NUM,
                       PHA1.PO_HEADER_ID
              order by 1,2
              ) ,
CONTRACT as (select PHA.SEGMENT1,
                    PHA.REVISION_NUM ,
                    PHA.PO_HEADER_ID,
                    PHA.ORG_ID,
                    PHA.VENDOR_ID,
                    PHA.VENDOR_SITE_ID,
                    PHA.CREATION_DATE,
                    PHA.AUTHORIZATION_STATUS,
                    PHA.CLOSED_CODE,
                    DCSA.PO_HEADER_ID DCS_HEADER_ID,
                    DCSA.RECONDUCTION_NUM  ,
                    DCSA.PERIODICITE_FACTURATION,
                    PHAA.SEGMENT1 CTR_NUM,
                    PHAA.REVISION_NUM CTR_REV ,
                    PHAA.START_DATE,
                    PHAA.END_DATE,
                    PHAA.BLANKET_TOTAL_AMOUNT,
                    PHAA.AUTHORIZATION_STATUS CTR_AUTHORIZATION_STATUS,
                    decode(PHA.ATTRIBUTE13,'OUI','Oui','Non') PMT_DIR,
                    decode(PHA.ATTRIBUTE14,'OUI','Oui','Non') PREST_UNIT,
                    PHAA.CLOSED_CODE CTR_CLOSED_CODE,
                    PAPF.FULL_NAME ,
                    'A',
                    sum(PLLA.QUANTITY) QUANTITY,
                    sum(PLLA.QUANTITY_RECEIVED) QUANTITY_RECEIVED,
                    sum(PLLA.QUANTITY_BILLED) QUANTITY_BILLED
                from PO.PO_HEADERS_ALL PHA 
                     inner join DKA.DKA_CONTRAT_SSTR_ARCHI DCSA on DCSA.COMMANDE_ID = PHA.PO_HEADER_ID
                     inner join PO.PO_HEADERS_ARCHIVE_ALL PHAA on PHAA.PO_HEADER_ID = DCSA.PO_HEADER_ID
                     inner join HR.PER_ALL_PEOPLE_F PAPF on PAPF.PERSON_ID = DCSA.SIGNATAIRE_CONTRAT
                     inner join PO.PO_LINE_LOCATIONS_ALL PLLA on PLLA.PO_HEADER_ID = PHA.PO_HEADER_ID
                where PHA.SEGMENT1 like '%ST%'
                   and PHA.TYPE_LOOKUP_CODE = 'STANDARD'
                   and DCSA.COMMANDE_VERSION = PHA.REVISION_NUM
                    and DCSA.REVISION_NUM = (select max(DCSA1.REVISION_NUM)
                                               from DKA.DKA_CONTRAT_SSTR_ARCHI DCSA1
                                               where DCSA1.PO_HEADER_ID = DCSA.PO_HEADER_ID
                                                 and DCSA1.RECONDUCTION_NUM = DCSA.RECONDUCTION_NUM )
                    and PHAA.REVISION_NUM = DCSA.REVISION_NUM
                    AND PAPF.EFFECTIVE_END_DATE =
                          (SELECT MAX (PAP1.EFFECTIVE_END_DATE)
                             FROM HR.PER_ALL_PEOPLE_F PAP1
                            WHERE PAP1.PERSON_ID = PAPF.PERSON_ID
                                  AND (PAP1.PERSON_TYPE_ID = 6
                                       OR PAP1.PERSON_TYPE_ID = 125))
                    and ((PHA.CLOSED_CODE like 'FINALLY CLOSED' and  PHAA.END_DATE > trunc(SYSDATE)) 
                     or  (PHA.CLOSED_CODE like 'CLOSED' and  PHAA.END_DATE > trunc(SYSDATE))
                     or   PHA.CLOSED_CODE like 'OPEN'
                     or   PHA.CLOSED_CODE is null)
                    and exists (select 1 from po_distributions_all pda0597, gl_code_combinations gcc0597 where pda0597.po_header_id = PHA.PO_HEADER_ID and gcc0597.code_combination_id = pda0597.code_combination_id and gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
                group by PHA.SEGMENT1,
                        PHA.REVISION_NUM ,
                        PHA.PO_HEADER_ID,
                        PHA.ORG_ID,
                        PHA.VENDOR_ID,
                        PHA.VENDOR_SITE_ID,
                        PHA.CREATION_DATE,
                        PHA.AUTHORIZATION_STATUS,
                        PHA.CLOSED_CODE,
                        DCSA.PO_HEADER_ID ,
                        DCSA.RECONDUCTION_NUM  ,
                        DCSA.PERIODICITE_FACTURATION,
                        PHAA.SEGMENT1 ,
                        PHAA.REVISION_NUM  ,
                        PHAA.START_DATE,
                        PHAA.END_DATE,
                        PHAA.BLANKET_TOTAL_AMOUNT,
                        PHAA.AUTHORIZATION_STATUS ,
                        decode(PHA.ATTRIBUTE13,'OUI','Oui','Non') ,
                        decode(PHA.ATTRIBUTE14,'OUI','Oui','Non') ,
                        PHAA.CLOSED_CODE ,
                        PAPF.FULL_NAME ,
                        'A'
                union
                select PHA.SEGMENT1,
                       PHA.REVISION_NUM,
                       PHA.PO_HEADER_ID,
                       PHA.ORG_ID,
                       PHA.VENDOR_ID,
                       PHA.VENDOR_SITE_ID,
                       PHA.CREATION_DATE,
                       PHA.AUTHORIZATION_STATUS,
                       PHA.CLOSED_CODE,
                       null ,
                       null,
                       Null,
                       PHAA.SEGMENT1,
                       PHAA.REVISION_NUM ,
                       null ,--PHAA.START_DATE,
                       null ,--PHAA.END_DATE,
                       null ,--PHAA.BLANKET_TOTAL_AMOUNT,
                       PHAA.AUTHORIZATION_STATUS,
                       decode(PHA.ATTRIBUTE13,'OUI','Oui','Non') ,
                       decode(PHA.ATTRIBUTE14,'OUI','Oui','Non') ,
                       PHAA.CLOSED_CODE,
                       PAP2.FULL_NAME ,
                       'B',
                       sum(PLLA.QUANTITY) ,
                       sum(PLLA.QUANTITY_RECEIVED) ,
                       sum(PLLA.QUANTITY_BILLED)
                from PO.PO_HEADERS_ALL PHA 
                     inner join PO.PO_HEADERS_ARCHIVE_ALL PHAA on PHAA.SEGMENT1 = substr(PHA.SEGMENT1,1,(INSTR(PHA.SEGMENT1,'S',6,1)-1))
                     inner join HR.PER_ALL_PEOPLE_F PAP2 on PAP2.PERSON_ID = PHAA.AGENT_ID
                     inner join PO.PO_LINE_LOCATIONS_ALL PLLA on PLLA.PO_HEADER_ID = PHA.PO_HEADER_ID
                where PHA.SEGMENT1 like '%ST%'
                  and PHA.TYPE_LOOKUP_CODE = 'STANDARD'
--                  and PHAA.START_DATE is not null
                  and PHAA.TYPE_LOOKUP_CODE = 'CONTRACT'
                  and PHAA.ATTRIBUTE4 in ('CONTRAT SOUS-TRAITANCE','CONTRAT DEPENDANT')
                  and to_char(PHAA.START_DATE,'YYYY') = case
                                                            when SUBSTR(PHA.SEGMENT1,(INSTR (PHA.SEGMENT1,'T',7,1)+1),1)=2
                                                            then SUBSTR(PHA.SEGMENT1,(INSTR (PHA.SEGMENT1,'T',7,1)+1),4)
                                                            else '20'||SUBSTR(PHA.SEGMENT1,(INSTR (PHA.SEGMENT1,'T',7,1)+1),2)  
                                                        end              
                  and (not exists (select DCSA.PO_HEADER_ID
                                    from DKA.DKA_CONTRAT_SSTR_ARCHI DCSA
                                   where DCSA.COMMANDE_ID = PHA.PO_HEADER_ID
                                     and DCSA.COMMANDE_VERSION = PHA.REVISION_NUM)
                  and PHAA.REVISION_NUM = (select max(PHAA11.REVISION_NUM) 
                                             from PO.PO_HEADERS_ARCHIVE_ALL PHAA11
                                            where PHAA11.SEGMENT1 = substr(PHA.SEGMENT1,1,(INSTR(PHA.SEGMENT1,'S',6,1)-1)) ) )
                  AND PAP2.EFFECTIVE_END_DATE =
                           (SELECT MAX (PAP3.EFFECTIVE_END_DATE)
                              FROM HR.PER_ALL_PEOPLE_F PAP3
                             WHERE PAP3.PERSON_ID = PAP2.PERSON_ID
                               AND (PAP3.PERSON_TYPE_ID = 6
                                OR PAP3.PERSON_TYPE_ID = 125))
                   and (PHA.CLOSED_CODE not like 'FINALLY CLOSED' 
                    or  PHA.CLOSED_CODE not like 'CLOSED')
                   and exists (select 1 from po_distributions_all pda0597, gl_code_combinations gcc0597 where pda0597.po_header_id = PHA.PO_HEADER_ID and gcc0597.code_combination_id = pda0597.code_combination_id and gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */
                group by PHA.SEGMENT1,
                           PHA.REVISION_NUM,
                           PHA.PO_HEADER_ID,
                           PHA.ORG_ID,
                           PHA.VENDOR_ID,
                           PHA.VENDOR_SITE_ID,
                           PHA.CREATION_DATE,
                           PHA.AUTHORIZATION_STATUS,
                           PHA.CLOSED_CODE,
                           null ,
                           null,
                           Null,
                           PHAA.SEGMENT1,
                           PHAA.REVISION_NUM ,
                           null ,
                           null ,
                           null ,
                           PHAA.AUTHORIZATION_STATUS,
                           decode(PHA.ATTRIBUTE13,'OUI','Oui','Non') ,
                           decode(PHA.ATTRIBUTE14,'OUI','Oui','Non') ,
                           PHAA.CLOSED_CODE,
                           PAP2.FULL_NAME ,
                           'B'
                order by 7,3
                )
select HAOU.NAME "UO"
        ,substr(HAOU.NAME,1,3) "Région"
        ,substr(HAOU.NAME,4,4) "Sté"
        ,CONTRACT.SEGMENT1 "Commande"
        ,CONTRACT.REVISION_NUM "V"
        ,CONTRACT.RECONDUCTION_NUM "R"
        ,CONTRACT.CREATION_DATE "Date création"
        ,PV.SEGMENT1 "Num Fourn"
        ,PV.VENDOR_NAME "Nom Fournisseur"
        ,PVSA.VENDOR_SITE_CODE "Code site"
        ,CONTRACT.AUTHORIZATION_STATUS "Statut Autorisation"
        ,CONTRACT.PMT_DIR "Pmt Dir Cde"
        ,CONTRACT.START_DATE"Début période"
        ,CONTRACT.END_DATE "Fin période"
        ,CONTRACT.CLOSED_CODE "Statut Fermeture"
        ,CONTRACT.CTR_NUM "Contrat"
        ,CONTRACT.CTR_REV "C"
        ,CONTRACT.FULL_NAME "Gestionnaire"
        ,CONTRACT.BLANKET_TOTAL_AMOUNT "Montant période"
        ,CONTRACT.CTR_AUTHORIZATION_STATUS "Autorisation Contrat"
        ,CONTRACT.PMT_DIR "Pmt dir Contrat"
        ,CONTRACT.PREST_UNIT "Prest. Unit."
        ,CONTRACT.CTR_CLOSED_CODE "Fermeture Contrat"
        ,CONTRACT.PERIODICITE_FACTURATION "Nbre Fac attendues"
        ,CONTRACT.QUANTITY "Qte Cde"
        ,CONTRACT.QUANTITY_RECEIVED "Qte rcv"
        ,CONTRACT.QUANTITY_BILLED "Qte Fac"
        ,sum(INVOICE.INV_NUM) "Nb Fact"
        ,sum(nvl(INVOICE.POSTED_AMOUNT,0)) "Montant Compta"
        ,sum(nvl(INVOICE.UNPOSTED_AMOUNT,0)) "Montant non Compta"
from CONTRACT
     inner join AP.AP_SUPPLIERS PV on PV.VENDOR_ID = CONTRACT.VENDOR_ID
     inner join AP.AP_SUPPLIER_SITES_ALL PVSA on PVSA.VENDOR_SITE_ID = CONTRACT.VENDOR_SITE_ID
     left outer join INVOICE on (CONTRACT.SEGMENT1 = INVOICE.SEGMENT1 and CONTRACT.REVISION_NUM = INVOICE.REVISION_NUM)
     inner join HR.HR_ALL_ORGANIZATION_UNITS HAOU on HAOU.ORGANIZATION_ID = CONTRACT.ORG_ID
group by HAOU.NAME
        ,substr(HAOU.NAME,1,3)
        ,substr(HAOU.NAME,4,4)
        ,CONTRACT.SEGMENT1 
        ,CONTRACT.REVISION_NUM 
        ,CONTRACT.RECONDUCTION_NUM 
        ,CONTRACT.CREATION_DATE
        ,PV.SEGMENT1 
        ,PV.VENDOR_NAME 
        ,PVSA.VENDOR_SITE_CODE 
        ,CONTRACT.AUTHORIZATION_STATUS 
        ,CONTRACT.PMT_DIR 
        ,CONTRACT.START_DATE
        ,CONTRACT.END_DATE 
        ,CONTRACT.CLOSED_CODE 
        ,CONTRACT.CTR_NUM 
        ,CONTRACT.CTR_REV 
        ,CONTRACT.FULL_NAME 
        ,CONTRACT.BLANKET_TOTAL_AMOUNT 
        ,CONTRACT.CTR_AUTHORIZATION_STATUS 
        ,CONTRACT.PMT_DIR 
        ,CONTRACT.PREST_UNIT 
        ,CONTRACT.CTR_CLOSED_CODE 
        ,CONTRACT.PERIODICITE_FACTURATION 
        ,CONTRACT.QUANTITY 
        ,CONTRACT.QUANTITY_RECEIVED 
        ,CONTRACT.QUANTITY_BILLED 
order by 1,4
;