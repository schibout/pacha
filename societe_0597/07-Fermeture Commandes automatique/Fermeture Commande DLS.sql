select * from (
SELECT 
       gcc.segment2 uo,
       gcc.segment1 Société,
       asp.segment1 "Numero_fournisseur",
       asp.vendor_name "Nom_fournisseur",
       pha.po_header_id,
       pha.segment1 Commande,
       pha.creation_date,
       pla.po_line_id,
       pla.line_num || '.' || pll.shipment_num || '.' ||
       pda.distribution_num line_num,
       pla.quantity * pla.unit_price montant,
       pt.task_number,
       gcc.segment8 code_projet_finance,
       gcc.segment6 centre_finance,
       gcc.segment7 affaire,
       pll.closed_date
        FROM po_headers_all            pha,
             po_lines_all              pla,
             ap_suppliers asp,
             po_vendor_sites_all       pvs,
             po_distributions_all  pda,
             po_line_locations_all pll,
             gl_code_combinations  gcc,
             pa_projects_all       ppa,
             pa_tasks              pt
       WHERE pla.po_header_id = pha.po_header_id
       and asp.vendor_id = pha.vendor_id
       and asp.vendor_id = pvs.vendor_id
         AND pla.po_line_id = pll.po_line_id
         AND pll.po_header_id = pha.po_header_id
         AND pt.task_id = pda.task_id
         AND pvs.vendor_site_id(+) = pha.vendor_site_id
         AND pha.type_lookup_code = 'STANDARD'
         AND pha.segment1 NOT LIKE '%ST%'
         AND pda.code_combination_id = gcc.code_combination_id
         AND pda.po_header_id = pha.po_header_id
         AND pll.line_location_id = pda.line_location_id
         AND pda.project_id = ppa.project_id
         AND gcc.segment2 = 'DLS'
         AND gcc.segment1 = '0597' /* FILTRE SOCIETE 0597 */
         and pll.closed_date >=   TO_DATE (to_char(trunc(sysdate,'MM'), 'DD/MM/YYYY'), 'DD/MM/YYYY')
         AND (pll.closed_reason like 'FERMETURE PAR SCRIPT : LIGNE DE COMMANDE ANTERIEURE AU%' or 
         pll.closed_reason like 'FERMETURE PAR SCRIPT : LIGNE DE COMMANDE SUR PROJET FERME%')
 ) sub1 order by 3 asc;
 