    SELECT 
  aia.invoice_num AS NUM_FACT,
    
  TRANSLATE(
    REPLACE(REPLACE(REPLACE(REPLACE(
      didi.hold_code,
      'Ã©', 'e'),
      'Ã¿', 'e'),
      'Ãª', 'e'),
      'Ã', 'A'
    ),
    'ÀÂÄÇÉÈÊËÎÏÔÖÙÛÜàâäçéèêëîïôöùûüÿ',
    'AAACEEEEIIOOUUUaaaceeeeii oouuuy'
  ) AS HOLD_CODE,
    
  TRANSLATE(
    REPLACE(REPLACE(REPLACE(REPLACE(
      dpm.message_text,
      'Ã©', 'e'),
      'Ã¿', 'e'),
      'Ãª', 'e'),
      'Ã', 'A'
    ),
    'ÀÂÄÇÉÈÊËÎÏÔÖÙÛÜàâäçéèêëîïôöùûüÿ',
    'AAACEEEEIIOOUUUaaaceeeeii oouuuy'
  ) 
 AS MOTIF
FROM 
  APPS.dka_iapfac_debloc_interface didi, 
  dka_program_messages dpm, 
  ap_invoices_all aia
WHERE 
  to_char(didi.record_id) = to_char(dpm.table_id)
  AND didi.invoice_id = aia.invoice_id
  AND dpm.table_name = 'DKA_IAPFAC_DEBLOC_INTERFACE'
  AND EXISTS (SELECT 1 FROM gl_code_combinations gcc0597 WHERE gcc0597.code_combination_id = aia.accts_pay_code_combination_id AND gcc0597.segment1 = '0597') /* FILTRE SOCIETE 0597 */