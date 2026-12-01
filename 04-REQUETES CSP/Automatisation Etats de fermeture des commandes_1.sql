  SELECT --gcc.segment2 region,
       gcc.segment2 uo,
       gcc.segment1 Société,
       pha.po_header_id,
       pha.segment1 Commande,
       pha.creation_date,
       pla.po_line_id,
       pla.line_num || '.' || pll.shipment_num || '.' ||
       pda.distribution_num line_num,
       pla.quantity * pla.unit_price montant,
       --ppa.segment1 code_projet,
       pt.task_number,
       gcc.segment8 code_projet_finance,
       --gcc.segment6 secteur
       gcc.segment6 centre_finance,
       gcc.segment7 affaire
      --dka_ibdsoc_tools_pkg.find_parent_acct_area_by_level(gcc.segment6,
      --                                                    4,
      --                                                    pda.creation_date) centre
      
        FROM po_headers_all            pha,
             po_lines_all              pla,
             po_vendor_sites_all       pvs,
             po_distributions_all  pda,
             po_line_locations_all pll,
             gl_code_combinations  gcc,
             pa_projects_all       ppa,
             pa_tasks              pt
       WHERE pla.po_header_id = pha.po_header_id
         AND pla.po_line_id = pll.po_line_id
         AND pll.po_header_id = pha.po_header_id
         AND pt.task_id = pda.task_id
         AND pvs.vendor_site_id(+) = pha.vendor_site_id
         AND pha.type_lookup_code = 'STANDARD'
         AND pla.closed_date IS NULL
         AND pha.closed_date IS NULL
         AND (pla.attribute2 IS NULL OR pla.attribute2 != 'OUI')
         AND pla.creation_date < add_months(sysdate, -12)
         AND pha.segment1 NOT LIKE '%ST%'
         AND pda.code_combination_id = gcc.code_combination_id
         AND pda.po_header_id = pha.po_header_id
         AND pll.line_location_id = pda.line_location_id
         AND pda.project_id = ppa.project_id
         AND gcc.segment2 = 'DOS'
         AND EXISTS (SELECT 'x'
                FROM po_line_locations_all plla
               WHERE plla.po_line_id = pla.po_line_id
                 AND plla.quantity_received != 0)
         AND NOT EXISTS
       (SELECT 'x'
                FROM po_distributions_all         pda1,
                     ap_invoice_distributions_all aid,
                     ap_holds_all                 ah
               WHERE pda1.po_distribution_id = aid.po_distribution_id
                 AND aid.invoice_id = ah.invoice_id
                 AND pda1.po_line_id = pla.po_line_id
                 AND ah.release_lookup_code IS NULL);
                 