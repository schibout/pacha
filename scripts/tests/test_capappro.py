# -*- coding: utf-8 -*-
"""
Tests du lanceur central et du script d'exécution, sans Oracle ni Google :
la base est un fichier SQLite, le Drive et les mails sont des doublures
(dossier tests/faux_libs).

    python -m pytest scripts/tests
"""
import json
import re
import sqlite3
import subprocess
import sys
from configparser import ConfigParser
from datetime import datetime
from pathlib import Path

import pandas as pd
import pytest

SCRIPTS = Path(__file__).resolve().parents[1]
FAUX_LIBS = Path(__file__).resolve().parent / "faux_libs"
INI_REEL = SCRIPTS / "config_lanceur_central.ini"
sys.path.insert(0, str(SCRIPTS))

import CapAppro_CENTRAL as C  # noqa: E402
import CapAppro_GENERIQUE_EXECUTION as G  # noqa: E402
import capappro_config as K  # noqa: E402


# =============================================================================
#                                   BANC D'ESSAI
# =============================================================================
class Banc:
    def __init__(self, tmp):
        self.tmp = tmp
        self.drive = tmp / "drive"
        for dossier in ("ENTREE", "SORTIE", "LOGS"):
            (self.drive / dossier).mkdir(parents=True)
        self.ini = tmp / "config_lanceur_central.ini"
        self.brut = ConfigParser(interpolation=None)
        self.brut.read(INI_REEL, encoding="utf-8")
        self.regler("fichiers", "connexions", tmp / "connexions.ini")
        self.regler("fichiers", "modele_mail_fin", SCRIPTS / "modele_mail_fin.html")
        self.regler("chemins", "bibliotheques", FAUX_LIBS)
        self.regler("chemins", "dossier_telechargement", tmp / "telechargements")
        self.regler("chemins", "script_execution", SCRIPTS / "CapAppro_GENERIQUE_EXECUTION.py")
        self.regler("execution", "pause_upload_secondes", 0)
        self.regler("dataviz", "pause_secondes", 0)

        base = tmp / "base.sqlite"
        with sqlite3.connect(base) as cx:
            cx.execute("create table factures (id_facture real, libelle text, montant real)")
            cx.executemany(
                "insert into factures values (?, ?, ?)",
                [(1.0, "Chauffage", 10.5), (None, "Sans identifiant", 20.0), (3.0, "Élec ; gaz", 0.125)],
            )
        (tmp / "connexions.ini").write_text(
            "[config_test]\nTYPE = SQLITE\nBASE_URL = local\nBASE_PORT = 0\n"
            f"BASE_SERVICE_NAME = {base}\nDB_USER = utilisateur\nDB_PASSWORD = motdepasse_secret\n",
            encoding="utf-8",
        )
        classeur = self.brut["ordonnanceur"]["spreadsheet_id"]
        (self.drive / f"{classeur}_data.csv").write_text(
            "configBDD;exécution;driveLogs\nconfig_test;oui;LOGS\n", encoding="utf-8"
        )
        self.classeur = classeur
        self.sql("factures.sql", "-- l'export des factures ;\nselect id_facture, libelle, montant from factures order by 2;\n")

    def regler(self, section, cle, valeur):
        self.brut[section][cle] = str(valeur)
        with self.ini.open("w", encoding="utf-8") as f:
            self.brut.write(f)

    def sql(self, nom, contenu, encodage="utf-8"):
        (self.drive / "ENTREE" / nom).write_bytes(contenu.encode(encodage))

    def lanceur(self, lignes, nom="LANCEUR.xlsx"):
        colonnes = ["Nom rêquete", "Type rêquete", "Exécution", "Nom fichier sortie", "formatHorodatage"]
        df = pd.DataFrame(lignes, columns=colonnes)
        df["Description requête"] = "colonne en plus, ignorée"
        df.to_excel(self.drive / "ENTREE" / nom, index=False)

    def projets(self, lignes):
        colonnes = ["IdExec", "ProjectName", "Exécution", "DownloadDossier_drive_id", "UploadDossier_drive_id",
                    "Copiedataviz", "filenameLanceur", "ListeDeDiffusion", "Date_expiration_requête", "config"]
        pd.DataFrame(lignes, columns=colonnes).to_csv(
            self.drive / f"{self.classeur}_Feuil1.csv", sep=";", index=False, encoding="utf-8"
        )

    def generique(self, **params):
        valeurs = dict(idExec="7", ProjectName="Projet de test", DownloadDossier_drive_id="ENTREE",
                       filenameLanceur="LANCEUR.xlsx", UploadDossier_drive_id="SORTIE", configBDD="config_test")
        valeurs.update(params)
        argv = [f"--{cle}={valeur}" for cle, valeur in valeurs.items() if valeur is not None]
        return G.main(argv + [f"--config={self.ini}"])

    def lire(self, nom):
        fichier = self.drive / nom
        if not fichier.is_file():
            return []
        return [json.loads(ligne) for ligne in fichier.read_text(encoding="utf-8").splitlines()]

    def mails(self, type_mail="mail"):
        return [m for m in self.lire("mails.jsonl") if m["type"] == type_mail]

    def sortie(self, nom):
        return (self.drive / "SORTIE" / nom).read_text(encoding="utf-8-sig")


@pytest.fixture
def banc(tmp_path, monkeypatch):
    b = Banc(tmp_path)
    monkeypatch.setenv("FAUX_DRIVE", str(b.drive))
    monkeypatch.delenv("RD_OPTION_IDEXEC", raising=False)
    monkeypatch.delenv(K.VARIABLE_ENV_CONFIG, raising=False)
    return b


# =============================================================================
#                                 CONFIGURATION
# =============================================================================
def test_ini_versionne_sans_secret_et_lisible():
    cfg = K.charger_config(INI_REEL)
    assert cfg.get("format_sortie", "separateur_csv") == ";"
    assert cfg.get("ordonnanceur", "formule_lien").startswith("=LIEN_HYPERTEXTE(")
    assert cfg.get("chemins", "dossier_telechargement").endswith("downloadFolder")
    assert cfg.get_bool("dataviz", "actif") is False
    texte = INI_REEL.read_text(encoding="utf-8").lower()
    assert "db_password" not in texte and "db_user" not in texte


def test_toutes_les_cles_lues_par_le_code_existent_dans_le_ini():
    brut = ConfigParser(interpolation=None)
    brut.read(INI_REEL, encoding="utf-8")
    motif = re.compile(r'\.get(?:_int|_float|_bool|_liste|_chemin)?\(\s*(?:"(\w+)"|(o)),\s*"(\w+)"')
    trouvees = set()
    for script in ("CapAppro_CENTRAL.py", "CapAppro_GENERIQUE_EXECUTION.py", "capappro_config.py"):
        for section, variable_o, cle in motif.findall((SCRIPTS / script).read_text(encoding="utf-8")):
            trouvees.add((section or "ordonnanceur", cle))
    assert len(trouvees) > 40
    trouvees.discard(("ordonnanceur", "col_"))  # préfixe des colonnes, complété dans une boucle
    for cle in ("id_exec", "projet", "execution", "drive_entree", "drive_sortie",
                "dataviz", "lanceur", "diffusion", "expiration", "config"):
        trouvees.add(("ordonnanceur", "col_" + cle))
    absentes = sorted(sc for sc in trouvees if not brut.has_option(*sc))
    assert absentes == []


def test_cle_manquante_donne_un_message_clair(banc):
    cfg = K.charger_config(banc.ini)
    with pytest.raises(K.ErreurConfiguration, match="cle_inconnue.*execution"):
        cfg.get("execution", "cle_inconnue")
    with pytest.raises(K.ErreurConfiguration, match="introuvable"):
        K.charger_config(banc.tmp / "absent.ini")


def test_aucune_valeur_d_exploitation_en_dur_dans_les_scripts():
    for script in ("CapAppro_CENTRAL.py", "CapAppro_GENERIQUE_EXECUTION.py"):
        code = (SCRIPTS / script).read_text(encoding="utf-8")
        for interdit in ("C:\\\\", "C:\\RPA", "@dalkia", "1bkXK77", "1QNJUUM", "dalkia.net", "RD_OPTION"):
            assert interdit not in code.split('"""', 2)[2], f"{interdit} en dur dans {script}"


# =============================================================================
#                              FONCTIONS UNITAIRES
# =============================================================================
@pytest.mark.parametrize("sql, attendu", [
    ("select 1 from dual;", "select 1 from dual"),
    ("select 'a;b' from dual;\n", "select 'a;b' from dual\n"),
    ("select 'l''été;' x from dual ;", "select 'l''été;' x from dual "),
    ("-- l'export ; du jour\nselect 1;", "-- l'export  du jour\nselect 1"),
    ("/* c'est ; */ select \"col;1\" from t;", "/* c'est  */ select \"col;1\" from t"),
    ("select /*+ parallel(4) */ a from t where b = 'x' -- fin;", "select /*+ parallel(4) */ a from t where b = 'x' -- fin"),
    ("select 'non fermée; from t;", "select 'non fermée from t"),
])
def test_retirer_points_virgules(sql, attendu):
    assert G.retirer_points_virgules(sql) == attendu


@pytest.mark.parametrize("encodage", ["utf-8", "utf-8-sig", "cp1252", "utf-16"])
def test_lire_sql_selon_encodage(tmp_path, encodage):
    fichier = tmp_path / "r.sql"
    fichier.write_bytes("select 'été' from dual".encode(encodage))
    assert G.lire_sql(fichier, "cp1252") == "select 'été' from dual"


@pytest.mark.parametrize("texte, attendu", [
    ("01/12/2025", datetime(2025, 12, 1)),
    ("31/12/2025", datetime(2025, 12, 31)),
    ("2025-12-01", datetime(2025, 12, 1)),
    ("2025-01-12 00:00:00", datetime(2025, 1, 12)),
])
def test_date_expiration_jour_avant_mois(texte, attendu):
    assert G.analyser_date_expiration(texte) == attendu


def test_nom_horodate():
    nom = G.nom_horodate("Export.csv", "YYYYMMDD")
    assert nom == "Export_" + datetime.now().strftime("%Y%m%d") + ".csv"


def test_colonnes_id_en_entiers():
    df = pd.DataFrame({"id_facture": [1.0, None, 3.0], "montant": [1.5, 2.0, None], "ident": ["a", "b", "c"]})
    G.convertir_colonnes_id(df, "id")
    assert df["id_facture"].to_list() == [1, "", 3]
    assert df["montant"].to_list()[0] == 1.5


def test_succes_sqlplus_quel_que_soit_l_encodage():
    messages = ["Procédure PL/SQL terminée avec succès", "PL/SQL procedure successfully completed"]
    encodages = ["utf-8", "cp1252", "cp850"]
    for encodage in encodages:
        assert G.sortie_sqlplus_reussie(("\n" + messages[0] + ".\n").encode(encodage), messages, encodages)
    assert not G.sortie_sqlplus_reussie(b"ORA-00942: table or view does not exist", messages, encodages)


def test_duree_au_dela_de_24_heures():
    assert K.formater_duree(64015) == "17:46:55"
    assert K.formater_duree(90000) == "25:00:00"


def test_cellule_vide():
    assert all(K.est_vide(v) for v in (None, "", "  ", "nan", float("nan")))
    assert not K.est_vide("0") and not K.est_vide(0)


# =============================================================================
#                      SCRIPT D'EXECUTION DE BOUT EN BOUT
# =============================================================================
def test_export_csv_complet(banc):
    banc.sql("litteral.sql", "select 'a;b' as valeur from factures where id_facture = 1;")
    banc.lanceur([
        ("factures.sql", "Export", "oui", "factures.csv", None),
        ("litteral.sql", "export", "OUI", "litteral.csv", "YYYYMMDD"),
        ("factures.sql", "export", "non", "ignore.csv", None),
    ])
    assert banc.generique() == 0

    # Comme avant la refonte : pandas met entre guillemets les décimaux formatés par float_format.
    lignes = banc.sortie("factures.csv").splitlines()
    assert lignes[0] == '"id_facture";"libelle";"montant"'
    assert lignes[1] == '1;"Chauffage";"10.50000"'
    assert lignes[2] == '"";"Sans identifiant";"20.00000"'
    assert lignes[3] == '3;"Élec ; gaz";"0.12500"'
    horodate = "litteral_" + datetime.now().strftime("%Y%m%d") + ".csv"
    assert banc.sortie(horodate).splitlines()[1] == '"a;b"'
    assert not (banc.drive / "SORTIE" / "ignore.csv").exists()

    (mail,) = banc.mails()
    assert mail["to"] == "dsin-rpa-run@dalkia.fr" and mail["cc"] is None
    assert mail["objet"] == "[Lanceur Central][Projet de test] Export SQLITE - Fin Exécution du robot"
    assert "factures.sql" in mail["corps"] and "Team Rpa" in mail["corps"] and "erreur" not in mail["corps"]
    assert [m["type"] for m in banc.lire("mails.jsonl")] == ["demarrage", "mail", "fin"]

    journal = banc.lire("journal.jsonl")
    (ajout,) = [e for e in journal if e["type"] == "append"]
    ligne = ajout["body"]["values"][0]
    assert ligne[0] == 7 and ligne[1] == "Projet de test" and ligne[4] == "OK"
    assert ajout["range"] == "'HistoExec'!A:F"
    (lien,) = [e for e in journal if e["type"] == "batchUpdate"]
    cellule = lien["body"]["requests"][0]["updateCells"]
    assert cellule["start"] == {"sheetId": 123, "rowIndex": 41, "columnIndex": 5}
    assert cellule["rows"][0]["values"][0]["userEnteredValue"]["formulaValue"] == (
        f'=LIEN_HYPERTEXTE("https://drive.google.com/drive/u/0/folders/LOGS";"{ligne[5]}")'
    )
    log = (banc.drive / "LOGS" / ligne[5]).read_text(encoding="utf-8")
    assert "3 ligne(s)" in log
    assert "motdepasse_secret" not in log


def test_mot_de_passe_jamais_affiche(banc, capsys):
    banc.lanceur([("factures.sql", "export", "oui", "factures.csv", None)])
    banc.generique()
    sortie = capsys.readouterr()
    assert "motdepasse_secret" not in sortie.out + sortie.err


def test_erreurs_signalees_sans_bloquer_les_autres_requetes(banc):
    banc.sql("ko.sql", "select * from table_absente;")
    banc.lanceur([
        ("ko.sql", "export", "oui", "ko.csv", None),
        ("absent_du_drive.sql", "export", "oui", "absent.csv", None),
        ("factures.sql", "export", "oui", "factures.txt", None),
        ("factures.sql", "export", "oui", "factures.csv", None),
    ])
    assert banc.generique(ListeDeDiffusion="metier@exemple.fr") == 1
    assert (banc.drive / "SORTIE" / "factures.csv").is_file()

    manquants, fin = banc.mails()
    assert "Fichiers manquants" in manquants["objet"] and "absent_du_drive.sql" in manquants["corps"]
    assert fin["to"] == "metier@exemple.fr" and fin["cc"] == "dsin-rpa-run@dalkia.fr"
    assert "Incident rencontré le" in fin["objet"]
    assert "table_absente" in fin["corps"] and "csv|xlsx" in fin["corps"]
    bilan = pd.read_html(__import__("io").StringIO(fin["corps"]))[0].values.tolist()
    assert bilan == [
        ["ko.sql", "KO", "-", "-"],
        ["factures.sql", "-", "KO", "-"],
        ["factures.sql", "OK", "OK", "OK"],
    ]
    (ajout,) = [e for e in banc.lire("journal.jsonl") if e["type"] == "append"]
    assert ajout["body"]["values"][0][4] == "KO"


@pytest.mark.parametrize("reglage", [("requetes_paralleles", 3), ("lignes_par_lot_csv", 2)])
def test_modes_parallele_et_par_lots_donnent_le_meme_fichier(banc, reglage):
    lignes = [("factures.sql", "export", "oui", f"factures_{i}.csv", None) for i in range(5)]
    banc.lanceur(lignes)
    assert banc.generique() == 0
    reference = banc.sortie("factures_0.csv")
    banc.regler("execution", *reglage)
    assert banc.generique() == 0
    for i in range(5):
        assert banc.sortie(f"factures_{i}.csv") == reference
    fin = banc.mails()[-1]
    assert [l[0] for l in pd.read_html(__import__("io").StringIO(fin["corps"]))[0].values.tolist()] == ["factures.sql"] * 5


def test_export_par_lots_resultat_vide(banc):
    banc.sql("vide.sql", "select id_facture, libelle from factures where 1 = 0;")
    banc.lanceur([("vide.sql", "export", "oui", "vide.csv", None)])
    banc.regler("execution", "lignes_par_lot_csv", 2)
    assert banc.generique() == 0
    assert banc.sortie("vide.csv").strip() == '"id_facture";"libelle"'


def test_export_excel(banc):
    pytest.importorskip("xlsxwriter")
    banc.lanceur([("factures.sql", "export", "oui", "factures.xlsx", None)])
    assert banc.generique() == 0
    df = pd.read_excel(banc.drive / "SORTIE" / "factures.xlsx", sheet_name="Sheet1")
    assert df["libelle"].to_list() == ["Chauffage", "Sans identifiant", "Élec ; gaz"]


def test_upload_reessaye_puis_reussi(banc):
    banc.lanceur([("factures.sql", "export", "oui", "factures.csv", None)])
    (banc.drive / "echecs_upload.txt").write_text("2")
    assert banc.generique() == 0
    assert (banc.drive / "SORTIE" / "factures.csv").is_file()


def test_upload_en_echec_definitif(banc):
    banc.lanceur([("factures.sql", "export", "oui", "factures.csv", None)])
    (banc.drive / "echecs_upload.txt").write_text("3")
    assert banc.generique() == 1
    assert "Upload du fichier sur le drive" in banc.mails()[-1]["corps"]


def test_dataviz_desactive_par_defaut(banc):
    cible = banc.tmp / "dataviz"
    cible.mkdir()
    banc.lanceur([("factures.sql", "export", "oui", "factures.csv", None)])
    assert banc.generique(copiedataviz=str(cible)) == 0
    assert list(cible.iterdir()) == []


def test_dataviz_active_copie_et_echec_non_bloquant(banc):
    banc.regler("dataviz", "actif", "oui")
    cible = banc.tmp / "dataviz"
    cible.mkdir()
    banc.lanceur([("factures.sql", "export", "oui", "factures.csv", None)])
    assert banc.generique(copiedataviz=str(cible)) == 0
    assert (cible / "factures.csv").is_file()

    assert banc.generique(copiedataviz=str(banc.tmp / "partage_injoignable")) == 0
    fin = banc.mails()[-1]
    assert "Fin Exécution" in fin["objet"] and "Copie du fichier sur le DataViz en échec" in fin["corps"]

    banc.regler("dataviz", "bloquant", "oui")
    assert banc.generique(copiedataviz=str(banc.tmp / "partage_injoignable")) == 1


def test_expiration_depassee_envoie_une_alerte(banc):
    banc.lanceur([("factures.sql", "export", "oui", "factures.csv", None)])
    assert banc.generique(requestExpirationDate="01/12/2025") == 0
    alerte = banc.mails()[-1]
    assert "Expiration" in alerte["objet"] and "01/12/2025" in alerte["corps"]
    nb = len(banc.mails())
    assert banc.generique(requestExpirationDate="31/12/2099") == 0
    assert len(banc.mails()) == nb + 1


def test_configuration_de_base_inconnue(banc):
    banc.lanceur([("factures.sql", "export", "oui", "factures.csv", None)])
    assert banc.generique(configBDD="config_inconnue") == 1
    fin = banc.mails()[-1]
    assert "config_inconnue" in fin["corps"]
    (ajout,) = [e for e in banc.lire("journal.jsonl") if e["type"] == "append"]
    assert ajout["body"]["values"][0][4] == "KO"


def _faux_sqlplus(banc, message):
    faux = banc.tmp / "faux_sqlplus.cmd"
    faux.write_text(f"@echo off\r\necho {message}\r\n", encoding="ascii")
    banc.regler("chemins", "sqlplus", faux)
    banc.regler("chemins", "dossier_travail_sqlplus", banc.tmp)


def test_script_de_procedure_reussi_puis_export(banc):
    _faux_sqlplus(banc, "PL/SQL procedure successfully completed.")
    banc.sql("preparation.sql", "begin null; end;\n/\n")
    banc.lanceur([
        ("preparation.sql", "script", "oui", None, None),
        ("factures.sql", "export", "oui", "factures.csv", None),
    ])
    assert banc.generique() == 0
    bilan = pd.read_html(__import__("io").StringIO(banc.mails()[-1]["corps"]))[0].values.tolist()
    assert bilan == [["preparation.sql", "OK", "-", "-"], ["factures.sql", "OK", "OK", "OK"]]


def test_script_de_procedure_en_erreur(banc):
    _faux_sqlplus(banc, "ORA-00942: table or view does not exist")
    banc.sql("preparation.sql", "begin null; end;\n/\n")
    banc.lanceur([("preparation.sql", "script", "oui", None, None)])
    assert banc.generique() == 1
    corps = banc.mails()[-1]["corps"]
    assert "ORA-00942" in corps and "motdepasse_secret" not in corps


# =============================================================================
#                               LANCEUR CENTRAL
# =============================================================================
def test_ids_demandes():
    assert C.lire_ids_demandes(None) is None
    assert C.lire_ids_demandes(" ") is None
    assert C.lire_ids_demandes("12, 37") == [12, 37]
    with pytest.raises(ValueError):
        C.lire_ids_demandes("12;37")


PROJET_OK = ("7", "Projet de test", "oui", "ENTREE", "SORTIE", "", "LANCEUR.xlsx", "", "", "config_test")


def test_selection_des_projets(banc):
    cfg = K.charger_config(banc.ini)
    df = pd.DataFrame([
        PROJET_OK,
        ("8.0", "Inactif", "non", "ENTREE", "SORTIE", "", "LANCEUR.xlsx", "", "", "config_test"),
        ("9", "Sans lanceur", "Oui", "ENTREE", "SORTIE", "", "", "", "", "config_test"),
        ("10", "DataViz seul", "oui", "ENTREE", "", r"\\partage\dataviz", "LANCEUR.xlsx", "", "", "config_test"),
        ("", "Sans identifiant", "oui", "ENTREE", "SORTIE", "", "LANCEUR.xlsx", "", "", "config_test"),
    ], columns=["IdExec", "ProjectName", "Exécution", "DownloadDossier_drive_id", "UploadDossier_drive_id",
                "Copiedataviz", "filenameLanceur", "ListeDeDiffusion", "Date_expiration_requête", "config"])
    projets, erreurs = C.selectionner_projets(df, cfg)
    assert [p["idExec"] for p in projets] == ["7"]
    assert projets[0]["ListeDeDiffusion"] is None
    assert len(erreurs) == 3 and "filenameLanceur" in erreurs[0] and "aucune destination" in erreurs[1]

    projets, erreurs = C.selectionner_projets(df, cfg, ids=[8, 10])
    assert projets == [] and len(erreurs) == 2

    banc.regler("dataviz", "actif", "oui")
    projets, _ = C.selectionner_projets(df, K.charger_config(banc.ini), ids=[10])
    assert [p["idExec"] for p in projets] == ["10"]


def test_commande_sans_shell(banc):
    cfg = K.charger_config(banc.ini)
    projet = {"idExec": "7", "ProjectName": 'Nom "piégé" & del *', "UploadDossier_drive_id": None,
              "DownloadDossier_drive_id": "-commence-par-un-tiret"}
    commande = C.construire_commande(cfg, projet)
    assert commande[0] == sys.executable
    assert commande[1].endswith("CapAppro_GENERIQUE_EXECUTION.py")
    assert '--ProjectName=Nom "piégé" & del *' in commande
    assert not any(a.startswith("--UploadDossier_drive_id") for a in commande)
    params, _ = G.lire_arguments(commande[2:])
    assert params["ProjectName"] == 'Nom "piégé" & del *'
    assert params["DownloadDossier_drive_id"] == "-commence-par-un-tiret"
    assert params["UploadDossier_drive_id"] is None


def test_central_de_bout_en_bout_avec_sous_processus(banc, monkeypatch):
    banc.lanceur([("factures.sql", "export", "oui", "factures.csv", None)])
    banc.projets([
        PROJET_OK,
        ("8", "Autre projet", "oui", "ENTREE", "SORTIE", "", "LANCEUR.xlsx", "", "", "config_test"),
        ("9", "Inactif", "non", "ENTREE", "SORTIE", "", "LANCEUR.xlsx", "", "", "config_test"),
    ])
    monkeypatch.setenv("RD_OPTION_IDEXEC", "7")
    assert C.main(chemin_config=banc.ini) == 0
    assert banc.sortie("factures.csv").splitlines()[1] == '1;"Chauffage";"10.50000"'
    ajouts = [e for e in banc.lire("journal.jsonl") if e["type"] == "append"]
    assert [a["body"]["values"][0][:2] for a in ajouts] == [[7, "Projet de test"]]
    assert banc.mails("erreur_robot") == []


def test_central_signale_un_projet_en_echec(banc):
    banc.lanceur([("factures.sql", "export", "oui", "factures.csv", None)])
    banc.projets([
        PROJET_OK,
        ("8", "Lanceur absent", "oui", "ENTREE", "SORTIE", "", "ABSENT.xlsx", "", "", "config_test"),
    ])
    banc.regler("execution", "projets_paralleles", 2)
    assert C.main(chemin_config=banc.ini) == 1
    assert (banc.drive / "SORTIE" / "factures.csv").is_file()
    (incident,) = banc.mails("erreur_robot")
    assert incident["to"] == "dsin-rpa-robot1@dalkia.fr"
    assert incident["objet"] == "[Lanceur Requêtes] - Incident(s) rencontré(s)"
    assert "8 - Lanceur absent" in incident["corps"] and "ABSENT.xlsx" in incident["corps"]
    assert "7 - Projet de test" not in incident["corps"]


def test_central_delai_depasse(banc):
    banc.projets([PROJET_OK])
    banc.regler("execution", "timeout_projet_secondes", 5)

    def trop_long(commande, **options):
        assert options["timeout"] == 5
        raise subprocess.TimeoutExpired(commande, options["timeout"])

    assert C.main(chemin_config=banc.ini, executer=trop_long) == 1
    assert "Durée maximale dépassée (5 s)" in banc.mails("erreur_robot")[0]["corps"]


# =============================================================================
#                    NOMS DE FICHIERS ET CONTENU DES MAILS
# =============================================================================
@pytest.mark.parametrize("nom, attendu", [
    ("SQL_En COURS AP CSP(1).sql", True),
    ("4. SQL_Encours_AP_CSP_0210_Optimisé.sql", True),
    ("export.csv", True),
    ("..\\ailleurs.csv", False),
    ("../ailleurs.csv", False),
    ("C:\\Windows\\x.csv", False),
    ("..", False),
    ("", False),
    ('a".sql', False),
    ("a\nHOST calc.sql", False),
])
def test_nom_simple(nom, attendu):
    assert G.est_nom_simple(nom) is attendu


def test_noms_dangereux_refuses(banc):
    banc.lanceur([
        ("factures.sql", "export", "oui", "..\\..\\hors_dossier.csv", None),
        ("factures.sql", "export", "oui", "horodate.csv", "/../YYYY"),
        ("factures.sql", "export", "oui", "ok.csv", None),
    ])
    assert banc.generique() == 1
    assert (banc.drive / "SORTIE" / "ok.csv").is_file()
    assert not list(banc.tmp.rglob("hors_dossier.csv"))
    assert not list(banc.tmp.rglob("horodate*"))
    corps = banc.mails()[-1]["corps"]
    assert "hors_dossier.csv" in corps and "invalide" in corps


def test_valeurs_echappees_dans_les_mails(banc):
    banc.sql("ko.sql", "select '<script>x</script>' from table_absente;")
    banc.lanceur([("ko.sql", "export", "oui", "ko.csv", None)])
    assert banc.generique(ProjectName="Projet <b>gras</b>", requestExpirationDate="01/01/2020") == 1
    fin, alerte = banc.mails()[-2:]
    assert "<script>" not in fin["corps"] and "&lt;script&gt;" in fin["corps"]
    assert "<b>gras</b>" not in alerte["corps"] and "&lt;b&gt;gras" in alerte["corps"]
