                    SELECT po_header_id, segment1
        FROM po_headers_all pha
       WHERE pha.closed_date IS NULL
         AND pha.type_lookup_code = 'STANDARD'
         AND EXISTS
       (SELECT 'x'
                FROM po_lines_all pla
               WHERE pla.closed_date = TRUNC(SYSDATE)
                 AND pla.closed_reason = 'FERMETURE PAR SCRIPT : LIGNE DE COMMANDE ANTERIEURE AU'
                 AND pla.po_header_id = pha.po_header_id)
         AND NOT EXISTS
       (SELECT 'x'
                FROM po_lines_all pla
               WHERE pla.closed_date IS NULL
                 AND pla.po_header_id = pha.po_header_id);