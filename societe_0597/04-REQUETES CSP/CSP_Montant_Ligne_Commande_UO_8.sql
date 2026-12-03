select houa.name UO, pha.segment1 Numero_Commande, pha.po_header_id ID_COMMANDE,  pha.vendor_site_id, plla.PO_line_id ID_LIGNE_COMMANDE, aila.invoice_id , plla.quantity * price_override  Montant_commandé, plla.amount_billed Montant_Facturé_Cumulé_par_ligne, aila.amount Montant_Ligne_HT, plla.quantity_received * price_override Montant_réceptioné
    , decode(apsa.payment_status_flag ,'Y', 'Réglée', 'N' , 'Non réglée' , 'P', 'Partiellement réglée') Statut_paiement, apsa.due_date date_echeance , pha.creation_date Date_creation_Oracle, pha.attribute11 Date_Creation_DS

--,    (select sum(aia.amount_paid) from ap_invoices_all aia where invoice_id in (select aila.invoice_id from ap_invoice_lines_all aila 
 --   where  aila.po_line_id = plla.po_line_id))  Montant_réglé_TTC_Factures
    --,
 --  ( select sum(aila.amount) from ap_invoice_lines_all aila 
   -- where  aila.po_line_id = plla.po_line_id and EXISTS (select 'X' from ap_invoices_all aia where aia.invoice_id = aila.invoice_id
  --  and nvl(aia.amount_paid, 0) <> 0 )) Montant_réglé_Ligne_HT
    from  po_headers_all pha 
                join PO_LINE_LOCATIONS_all plla on plla.po_header_id = pha.po_header_id
                 join  ap_invoice_lines_all aila on pha.po_header_id = aila.po_header_id and plla.line_location_id = aila.po_line_location_id and aila.line_type_lookup_code='ITEM'
                 and nvl(aila.discarded_flag, 'N') <> 'Y' and nvl(aila.cancelled_flag, 'N') <> 'Y'
                join AP_PAYMENT_SCHEDULES_ALL apsa on apsa.invoice_id = aila.invoice_id
                join hr_all_organization_units houa on houa.organization_id = pha.org_id
                 AND EXISTS (SELECT 1 FROM po_distributions_all pda0597, gl_code_combinations gcc0597 WHERE pda0597.line_location_id = plla.line_location_id AND pda0597.code_combination_id = gcc0597.code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */

                where EXISTS (select 'X' from AP_PAYMENT_SCHEDULES_ALL APPSA, ap_invoice_lines_all aila2
                     where     aila2.INVOICE_ID = APPSA.INVOICE_ID  --and api.org_id =5767 --and api.attribute9='RPF'-- and api.invoice_num like 'REFAC%' --and api.invoice_id in (5156033)
                        AND APPSA.AMOUNT_REMAINING <> 0 and aila2.po_header_id = pha.po_header_id);
                        
                    