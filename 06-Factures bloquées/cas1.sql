select houa.name,
 aia.invoice_id,
 aia.invoice_num,
 aia.invoice_date,
 aia.invoice_amount,
 (select a.due_date from ap_payment_schedules_all a where a.invoice_id = aia.invoice_id and rownum=1) as Date_echeance,
 NVL(PH.CLM_DOCUMENT_NUMBER, PH.SEGMENT1) PO_NUMBERS, --aha.po_numbers,
 NVL(PL.LINE_NUM_DISPLAY, TO_CHAR(PL.LINE_NUM)) PO_LINE_NUM, --aha.po_line_num,
 --aha.shipment_billed,
 DECODE(PLT.MATCHING_BASIS,'QUANTITY',PLL.QUANTITY_BILLED,'AMOUNT',PLL.AMOUNT_BILLED) SHIPMENT_BILLED,
 --aha.shipment_received ,
 DECODE(PLT.MATCHING_BASIS,'QUANTITY',PLL.QUANTITY_RECEIVED,'AMOUNT',PLL.AMOUNT_RECEIVED) SHIPMENT_RECEIVED,
 aha.creation_date Date_creation_blocage,
 case when EXISTS (select 'X' from dka_iporec_interface b where b.document_num = NVL(PH.CLM_DOCUMENT_NUMBER, PH.SEGMENT1)  and b.statut like 'REJECTE%') then 'Oui' else 'Non' end as "Rejet_reception",
case when EXISTS (select 'X' from dka_iporec_reporting_interface b where b.document_num = NVL(PH.CLM_DOCUMENT_NUMBER, PH.SEGMENT1)  and b.statut ='DELETED' and not EXISTS(select 'X' from dka_iporec_reporting_interface c where NVL(PH.CLM_DOCUMENT_NUMBER, PH.SEGMENT1)  = c.document_num and c.statut <>'DELETED')) then 'Oui' else 'Non' end as "Reception_Supprimee",
(select creation_date from dka_iapfac_debloc_repor_interf didri where didri.hold_id = aha.hold_id and didri.response_code ='DKA_TRAITE_IVALUA' and rownum=1) as Date_Retour_DS, 
(select count(distinct hold_id) from ap_holds_all c where c.invoice_id = aia.invoice_id and c.release_reason is null and c.hold_lookup_code <> 'QTY REC') as Nb_Blocage_Ouvert_Hors_REC,
case WHen EXISTS (select 'X' from ap_holds_all c where c.invoice_id = aia.invoice_id and c.release_reason is null and c.hold_lookup_code like 'En litige%')
then 'Oui' else 'Non' end as "Presence Litige"
from AP_HOLDS_ALL aha ,
 ap_invoices_all aia ,
 --
 PO_HEADERS_ALL        PH,
 PO_LINES_ALL          PL,
 PO_LINE_TYPES	      PLT,
 PO_LINE_LOCATIONS_ALL PLL,
 PO_RELEASES_ALL       PRL,
 RCV_TRANSACTIONS      RTXN,
 RCV_SHIPMENT_LINES    RSL,
 RCV_SHIPMENT_HEADERS  RSH,
 HR_LOCATIONS          HL,
 --
 hr_all_organization_units houa 
 where aia.invoice_id = aha.invoice_id 
 and aha.hold_lookup_code ='QTY REC' 
 --and shipment_billed <> shipment_received 
 And (DECODE(PLT.MATCHING_BASIS,'QUANTITY',PLL.QUANTITY_BILLED,
   	 'AMOUNT',PLL.AMOUNT_BILLED)
     <>
 DECODE(PLT.MATCHING_BASIS,'QUANTITY',PLL.QUANTITY_RECEIVED,
   	 'AMOUNT',PLL.AMOUNT_RECEIVED)     )
 and aha.release_reason is null
 --
 AND    AHA.LINE_LOCATION_ID     = PLL.LINE_LOCATION_ID (+)
 AND    PLL.PO_LINE_ID          = PL.PO_LINE_ID (+)
 AND    PL.LINE_TYPE_ID		= PLT.LINE_TYPE_ID (+)
 AND    PLL.PO_HEADER_ID        = PH.PO_HEADER_ID (+)
 AND    PLL.SHIP_TO_LOCATION_ID = HL.LOCATION_ID (+)
 AND    PLL.PO_RELEASE_ID       = PRL.PO_RELEASE_ID (+)
 AND    AHA.RCV_TRANSACTION_ID   = RTXN.TRANSACTION_ID (+)
 AND    RTXN.SHIPMENT_LINE_ID   = RSL.SHIPMENT_LINE_ID (+)
 AND    RSL.SHIPMENT_HEADER_ID  = RSH.SHIPMENT_HEADER_ID (+)
    --
and EXISTS (select 'X' from dka_iapfac_debloc_repor_interf didri where didri.hold_id = aha.hold_id and didri.response_code ='DKA_TRAITE_IVALUA')
and aia.org_id = houa.organization_id
;