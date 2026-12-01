    select receipt_num AS RECEIPT_NUM,
    document_num AS COMMANDE,
    message_text
 AS MOTIF
from dka_iporec_interface dih, dka_program_messages dpm
where to_char(dih.record_id) = to_char(dpm.table_id)
and dpm.table_name ='DKA_IPOREC_INTERFACE'