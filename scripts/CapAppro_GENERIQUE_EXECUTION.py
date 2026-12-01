# -*- coding: utf-8 -*-
"""
Exécution générique des requêtes d'un projet de l'ordonnanceur central.

Created on Tue Dec  5 12:08:13 2023
@author: jguedes
V2.0 - configuration entièrement externalisée (config_lanceur_central.ini),
       traitement découpé en fonctions, exports parallélisables, copie DataViz
       désactivable et non bloquante.

Appelé par CapAppro_CENTRAL.py, une fois par projet.
"""
import argparse
import csv
import html
import locale
import logging
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from pathlib import Path

import pandas as pd

from capappro_config import (
    ErreurConfiguration,
    charger_bibliotheques,
    charger_config,
    est_vide,
    formater_duree,
)

PARAMETRES = (
    "idExec",
    "ProjectName",
    "DownloadDossier_drive_id",
    "filenameLanceur",
    "UploadDossier_drive_id",
    "copiedataviz",
    "requestExpirationDate",
    "configBDD",
    "ListeDeDiffusion",
)

COLONNES_BILAN = [
    "nom_Element",
    "statut_ExcRequest",
    "statut_EnregistrementLocal",
    "statut_EnregistrementDistant",
]


class ArretTraitement(Exception):
    """Erreur déjà enregistrée qui empêche de poursuivre le projet."""


# =============================================================================
#                       FONCTIONS SANS EFFET DE BORD
# =============================================================================
def ech(valeur):
    """Echappe une valeur variable avant de l'insérer dans le HTML d'un mail."""
    return html.escape(str(valeur))


def texte_brut(message_html):
    """Version sans balises d'un message HTML, pour les logs et la console."""
    return html.unescape(re.sub(r"<[^>]+>", " ", message_html))


def est_nom_simple(nom):
    """
    Vrai si `nom` est un simple nom de fichier : ni dossier, ni '..', ni guillemet,
    ni caractère de contrôle. Les noms viennent du classeur lanceur et du Drive :
    ils servent à construire des chemins et la commande passée à sqlplus.
    """
    nom = str(nom)
    if nom.strip(". ") == "":
        return False
    if any(ord(c) < 32 for c in nom) or any(c in nom for c in '<>:"/\\|?*'):
        return False
    return os.path.basename(nom) == nom


def lire_sql(chemin, encodage_secours):
    """Lit un fichier SQL en UTF-8 (avec ou sans BOM), UTF-16, sinon dans l'encodage de secours."""
    brut = Path(chemin).read_bytes()
    if brut.startswith((b"\xff\xfe", b"\xfe\xff")):
        return brut.decode("utf-16")
    try:
        return brut.decode("utf-8-sig")
    except UnicodeDecodeError:
        return brut.decode(encodage_secours)


def retirer_points_virgules(sql):
    """
    Supprime les ';' du SQL, sauf ceux placés dans une chaîne '...' ou un
    identifiant "...". Les commentaires sont reconnus pour qu'une apostrophe
    dans un commentaire ne soit pas prise pour un début de chaîne.
    """
    sortie = []
    etat = "code"
    i, n = 0, len(sql)
    while i < n:
        c = sql[i]
        deux = sql[i:i + 2]
        if etat == "code":
            if deux == "--":
                etat = "ligne"
                sortie.append(deux)
                i += 2
                continue
            if deux == "/*":
                etat = "bloc"
                sortie.append(deux)
                i += 2
                continue
            if c == ";":
                i += 1
                continue
            if c == "'":
                etat = "chaine"
            elif c == '"':
                etat = "identifiant"
        elif etat == "ligne":
            if c == ";":
                i += 1
                continue
            if c == "\n":
                etat = "code"
        elif etat == "bloc":
            if deux == "*/":
                etat = "code"
                sortie.append(deux)
                i += 2
                continue
            if c == ";":
                i += 1
                continue
        elif etat == "chaine":
            if deux == "''":
                sortie.append(deux)
                i += 2
                continue
            if c == "'":
                etat = "code"
        elif etat == "identifiant":
            if c == '"':
                etat = "code"
        sortie.append(c)
        i += 1
    if etat in ("chaine", "identifiant", "bloc"):
        # Guillemets non appariés : l'analyse n'est pas fiable, on revient au
        # comportement historique (suppression de tous les ';').
        logging.warning("SQL avec guillemets ou commentaire non fermés : suppression de tous les ';'")
        return sql.replace(";", "")
    return "".join(sortie)


def nom_horodate(nom_fichier, format_horodatage):
    """Ajoute _<horodatage> avant l'extension. Format : DD, MM, YYYY, YY."""
    format_python = (
        format_horodatage.replace("DD", "%d")
        .replace("MM", "%m")
        .replace("YYYY", "%Y")
        .replace("YY", "%y")
    )
    horodatage = datetime.now().strftime(format_python)
    chemin = Path(nom_fichier)
    return str(chemin.with_name(f"{chemin.stem}_{horodatage}{chemin.suffix}"))


def analyser_date_expiration(texte):
    """Date d'expiration : format ISO (2025-12-31) ou français jour/mois/année."""
    texte = str(texte).strip()
    iso = re.match(r"^(\d{4})-(\d{1,2})-(\d{1,2})(?:[T ](\d{1,2}):(\d{2})(?::(\d{2}))?)?", texte)
    if iso:
        a, m, j, h, mi, s = iso.groups()
        return datetime(int(a), int(m), int(j), int(h or 0), int(mi or 0), int(s or 0))
    from dateutil.parser import parse

    return parse(texte, dayfirst=True)


def taille_lisible(chemin):
    return str(round(os.path.getsize(chemin) / 1024 ** 2, 3)) + " MB"


def nom_fichier_sur(texte):
    """Remplace les caractères interdits dans un nom de fichier Windows."""
    return re.sub(r'[\\/:*?"<>|]', "_", str(texte))


def convertir_colonnes_id(df, prefixe):
    """Les colonnes décimales dont le nom commence par le préfixe sont écrites en entiers, vide si absent."""
    if not prefixe:
        return df
    for colonne, type_colonne in df.dtypes.to_dict().items():
        if str(type_colonne) == "float64" and str(colonne).startswith(prefixe):
            valeurs = df[colonne].fillna(0).apply(math.trunc)
            df[colonne] = valeurs.astype(object).where(valeurs != 0, "")
    return df


def sortie_sqlplus_reussie(brut, messages, encodages):
    """Vrai si la sortie de sqlplus contient un des messages de succès, quel que soit l'encodage."""
    for message in messages:
        for encodage in encodages:
            try:
                if message.encode(encodage) in brut:
                    return True
            except (UnicodeEncodeError, LookupError):
                continue
    return False


def decoder_tolerant(brut, encodages):
    for encodage in encodages:
        try:
            return brut.decode(encodage)
        except (UnicodeDecodeError, LookupError):
            continue
    return brut.decode("latin-1", errors="replace")


def lire_arguments(argv=None):
    parser = argparse.ArgumentParser(description="Exécution des requêtes d'un projet.")
    for nom in PARAMETRES:
        parser.add_argument("--" + nom, default=None)
    parser.add_argument("--config", default=None, help="Chemin du fichier .ini (optionnel).")
    args = vars(parser.parse_args(argv))
    chemin_config = args.pop("config")
    params = {cle: (None if est_vide(valeur) else str(valeur).strip()) for cle, valeur in args.items()}
    return params, chemin_config


# =============================================================================
#                           EXECUTION D'UN PROJET
# =============================================================================
class Execution:
    def __init__(self, cfg, params, gdrive_cls, mail_cls, moteur=None):
        self.cfg = cfg
        self.p = params
        self.gdrive_cls = gdrive_cls
        self.mail = mail_cls()
        self.moteur = moteur
        self.erreurs = []
        self.avertissements = []
        self.bilan = []
        self.type_bdd = ""
        self.connexion = {}
        self.drive_entree = None
        self.drive_sortie = None
        self.id_dossier_sortie = None
        self.lignes = []
        self.nb_exports = 0
        self.debut = datetime.now()
        self.projet = params.get("ProjectName") or ""
        self.nom_robot = cfg.get("mail", "nom_robot_projet").format(projet=self.projet)
        self.jeton = cfg.get("ordonnanceur", "jeton")

        defaut = cfg.get("mail", "destinataire_defaut")
        if params.get("ListeDeDiffusion"):
            self.destinataires = params["ListeDeDiffusion"]
            self.copie = defaut
        else:
            self.destinataires = defaut
            self.copie = None

    # ------------------------------------------------------------------
    def erreur(self, message_html, detail=""):
        """Enregistre une erreur : elle figurera dans le mail et mettra le projet en KO."""
        self.erreurs.append(message_html)
        logging.error(texte_brut(message_html) + (("\n" + detail) if detail else ""))
        print("[ERROR]", texte_brut(message_html), detail)

    def avertir(self, message_html):
        self.avertissements.append(message_html)
        logging.warning(texte_brut(message_html))
        print("[AVERTISSEMENT]", texte_brut(message_html))

    def objet(self, cle):
        return self.cfg.get("mail", cle).format(
            robot=self.nom_robot,
            type_bdd=self.type_bdd,
            date=self.debut.strftime(self.cfg.get("mail", "format_date")),
        )

    # ------------------------------------------------------------------
    def preparer_dossiers(self):
        cfg = self.cfg
        date_jour = self.debut.strftime("%Y-%m-%d")
        horodatage = self.debut.strftime("%Y-%m-%d_%H-%M-%S")
        self.dossier_base = os.path.join(cfg.get("chemins", "dossier_telechargement"), date_jour)
        os.makedirs(self.dossier_base, exist_ok=True)
        self.dossier_temp = tempfile.TemporaryDirectory(dir=self.dossier_base)
        racine = self.dossier_temp.name
        # Les bibliothèques Drive attendent un dossier terminé par un séparateur.
        self.dossier_scripts = os.path.join(racine, "batProcedure") + os.sep
        self.dossier_sortie = os.path.join(racine, "extractFiles") + os.sep
        self.dossier_requetes = os.path.join(racine, "requetes") + os.sep
        for dossier in (self.dossier_scripts, self.dossier_sortie, self.dossier_requetes):
            os.makedirs(dossier, exist_ok=True)

        self.fichier_log = os.path.join(
            self.dossier_base, nom_fichier_sur(self.projet) + "_" + horodatage + ".log"
        )
        racine_log = logging.getLogger()
        for handler in list(racine_log.handlers):
            racine_log.removeHandler(handler)
            handler.close()
        handler = logging.FileHandler(self.fichier_log, mode="w", encoding="utf-8")
        handler.setFormatter(
            logging.Formatter(
                "%(asctime)s - [ %(levelname)s ] - %(message)s",
                datefmt=cfg.get("execution", "format_date_log"),
            )
        )
        racine_log.addHandler(handler)
        racine_log.setLevel(getattr(logging, cfg.get("execution", "niveau_log").upper(), logging.INFO))
        self._handler_log = handler

    # ------------------------------------------------------------------
    def lire_connexion(self):
        section = self.p.get("configBDD")
        try:
            if not section:
                raise ErreurConfiguration("Le paramètre configBDD n'est pas renseigné.")
            self.connexion = {
                cle: self.cfg.get(section, cle)
                for cle in ("DB_USER", "DB_PASSWORD", "BASE_URL", "BASE_PORT", "BASE_SERVICE_NAME", "TYPE")
            }
            self.type_bdd = self.connexion["TYPE"]
        except ErreurConfiguration as err:
            self.erreur("ERROR lecture du fichier de configuration.<br>" + ech(err) + "<br>")
            raise ArretTraitement()

    def creer_moteur(self):
        if self.moteur is not None:
            return
        import sqlalchemy
        from urllib.parse import quote_plus

        cx = self.connexion
        utilisateur, mot_de_passe = quote_plus(cx["DB_USER"]), quote_plus(cx["DB_PASSWORD"])
        try:
            print("connexion à la base de données\nDB_USER=" + cx["DB_USER"])
            if self.type_bdd == "ORACLE":
                import cx_Oracle

                cx_Oracle.init_oracle_client(lib_dir=self.cfg.get("chemins", "client_oracle_bin"))
                hote = cx["BASE_URL"] + (":" + cx["BASE_PORT"] if cx["BASE_PORT"] else "")
                url = (
                    f"oracle+cx_oracle://{utilisateur}:{mot_de_passe}@{hote}"
                    f"/?service_name={cx['BASE_SERVICE_NAME']}"
                )
                self.moteur = sqlalchemy.create_engine(
                    url, arraysize=self.cfg.get_int("execution", "arraysize")
                )
            elif self.type_bdd == "SQLSERVER":
                url = (
                    f"mssql+pyodbc://{utilisateur}:{mot_de_passe}@{cx['BASE_URL']}"
                    f"/{cx['BASE_SERVICE_NAME']}?driver={self.cfg.get('execution', 'pilote_sqlserver')}"
                )
                self.moteur = sqlalchemy.create_engine(url)
            elif self.type_bdd == "SQLITE":
                # Base fichier locale : sert aux essais sur un poste sans accès Oracle.
                self.moteur = sqlalchemy.create_engine("sqlite:///" + cx["BASE_SERVICE_NAME"])
            else:
                raise ErreurConfiguration(
                    f"TYPE de base inconnu : '{self.type_bdd}' (ORACLE, SQLSERVER ou SQLITE)."
                )
        except Exception as err:
            self.erreur(
                "<br><b>Error Configuration</b> : <br>Erreur dans la préparation de la connexion "
                "à la base de données.<br>" + ech(err) + "<br>"
            )
            raise ArretTraitement()

    # ------------------------------------------------------------------
    def recuperer_fichiers(self):
        """Télécharge le lanceur et les fichiers SQL à exécuter, et prépare la liste des lignes."""
        cfg, p = self.cfg, self.p
        col_nom = cfg.get("lanceur", "col_nom")
        col_type = cfg.get("lanceur", "col_type")
        col_exec = cfg.get("lanceur", "col_execution")
        col_sortie = cfg.get("lanceur", "col_sortie")
        col_horo = cfg.get("lanceur", "col_horodatage")
        try:
            if p.get("UploadDossier_drive_id"):
                self.drive_sortie = self.gdrive_cls(p["UploadDossier_drive_id"], token=self.jeton)
                self.id_dossier_sortie = self.drive_sortie.getRootFolderId()
            self.drive_entree = self.gdrive_cls(p["DownloadDossier_drive_id"], token=self.jeton)

            lanceur = p["filenameLanceur"]
            try:
                id_lanceur = self.drive_entree.get_Element_id(lanceur)
                self.drive_entree.download_fileById(id_lanceur, folder_path=self.dossier_requetes)
            except Exception as err:
                self.erreur(
                    "<br><b>Error</b> : Le Fichier <b>" + ech(lanceur)
                    + "</b> n'a pas pu être téléchargé depuis le drive.<br>" + ech(err) + "<br>"
                )
                raise ArretTraitement()

            elements = self.drive_entree.get_childrenFolder(p["DownloadDossier_drive_id"], filesOnly=True)
            fichiers_drive = pd.DataFrame(elements, columns=["id", "name"])

            demandes = pd.read_excel(
                os.path.join(self.dossier_requetes, lanceur),
                usecols=[col_nom, col_type, col_exec, col_sortie, col_horo],
            )
            valeur_oui = cfg.get("lanceur", "valeur_execution").lower()
            demandes = demandes.loc[demandes[col_exec].astype(str).str.lower() == valeur_oui]

            jointure = pd.merge(
                demandes, fichiers_drive, left_on=col_nom, right_on="name", how="left", indicator=True
            )
            manquants = jointure.loc[jointure["_merge"] == "left_only", col_nom].astype(str).to_list()
            if manquants:
                liste = "- " + "\n- ".join(manquants)
                try:
                    self.mail.sendMail(
                        self.destinataires,
                        self.objet("objet_fichiers_manquants"),
                        f"Les fichiers suivants sont manquants sur le drive\n{liste}",
                        msgToCC=self.copie,
                    )
                except Exception as err:
                    logging.error("Envoi du mail des fichiers manquants impossible\n" + str(err))
                self.erreur(
                    "Les fichiers suivants sont manquants sur le drive<br><b>"
                    + ech(liste).replace("\n", "<br>") + "</b><br>"
                )

            presents = jointure.loc[jointure["_merge"] == "both"].drop(columns=["_merge"])
            types = presents[col_type].astype(str).str.lower()
            type_export = cfg.get("lanceur", "type_export").lower()
            type_script = cfg.get("lanceur", "type_script").lower()
            a_traiter = presents.loc[types.isin([type_export, type_script])]

            # Ces noms servent à construire des chemins et la commande sqlplus :
            # seuls de simples noms de fichier sont acceptés.
            valides = [
                est_nom_simple(l[col_nom])
                and (est_vide(l[col_sortie]) or est_nom_simple(str(l[col_sortie]).strip()))
                for _, l in a_traiter.iterrows()
            ]
            refuses = [
                f"{l[col_nom]} -> {l[col_sortie]}"
                for (_, l), valide in zip(a_traiter.iterrows(), valides) if not valide
            ]
            if refuses:
                self.erreur(
                    "<br><b>Error</b> : lignes ignorées, nom de requête ou de fichier de sortie invalide "
                    "(dossier, '..', guillemet ou caractère interdit)<br>- "
                    + "<br>- ".join(ech(r) for r in refuses) + "<br>"
                )
            a_traiter = a_traiter.loc[valides]

            try:
                self.drive_entree.downloadDocuments(
                    a_traiter["id"].to_list(), a_traiter["name"].to_list(), self.dossier_requetes
                )
            except Exception as err:
                self.erreur(
                    "<br><b>Error</b> : Erreur lors du téléchargement des fichiers de requêtes<br>"
                    + ech(err) + "<br>"
                )
                raise ArretTraitement()
            telecharges = set(os.listdir(self.dossier_requetes))
            absents = [nom for nom in a_traiter["name"].to_list() if nom not in telecharges]
            if absents:
                self.erreur(
                    "<br><b>Error</b> : Erreur lors du téléchargement des fichiers de requêtes<br>- "
                    + "<br>- ".join(ech(a) for a in absents) + "<br>"
                )

            # Ordre du classeur lanceur.
            a_traiter = a_traiter.sort_index()
            self.lignes = []
            for _, ligne in a_traiter.iterrows():
                type_ligne = str(ligne[col_type]).lower()
                self.lignes.append({
                    "nom": str(ligne[col_nom]),
                    "type": "script" if type_ligne == type_script else "export",
                    "sortie": "" if est_vide(ligne[col_sortie]) else str(ligne[col_sortie]).strip(),
                    "horodatage": "" if est_vide(ligne[col_horo]) else str(ligne[col_horo]).strip(),
                })
            self.nb_exports = sum(1 for ligne in self.lignes if ligne["type"] == "export")
        except ArretTraitement:
            raise
        except Exception as err:
            self.erreur(
                "<br><u> - Error Google DRIVE - </u><br> Une Erreur est survenue pendant la phase "
                "de récupération des fichiers sur le DRIVE<br>" + ech(err) + "<br>"
            )
            raise ArretTraitement()

    # ------------------------------------------------------------------
    def executer_lignes(self):
        """Scripts en séquence ; les exports consécutifs peuvent s'exécuter en parallèle."""
        logging.info(f"{self.projet} - LANCEMENT DE L EXECUTION DE L ENSEMBLE DES REQUETES")
        parallele = max(1, self.cfg.get_int("execution", "requetes_paralleles"))
        numero = 0
        lot = []

        def vider_lot():
            if not lot:
                return
            if parallele == 1 or len(lot) == 1:
                for num, ligne in lot:
                    self.publier(self.extraire(ligne, num))
            else:
                with ThreadPoolExecutor(max_workers=parallele) as pool:
                    futurs = [pool.submit(self.extraire, ligne, num) for num, ligne in lot]
                    for futur in futurs:
                        self.publier(futur.result())
            del lot[:]

        for ligne in self.lignes:
            if ligne["type"] == "script":
                vider_lot()
                self.executer_script(ligne)
            else:
                numero += 1
                lot.append((numero, ligne))
        vider_lot()

    # ------------------------------------------------------------------
    def executer_script(self, ligne):
        """Lance un script de procédure avec sqlplus. Le mot de passe passe par l'entrée standard."""
        nom = ligne["nom"]
        cfg, cx = self.cfg, self.connexion
        debut = time.time()
        logging.info("Lancement du script :: " + nom)
        print("Lancement du script ::", nom)
        try:
            chemin = os.path.join(self.dossier_requetes, nom)
            fichier_sortie = os.path.join(self.dossier_scripts, Path(nom).stem + ".txt")
            commandes = ""
            if cfg.get_bool("execution", "arret_sur_erreur_sql"):
                commandes += "WHENEVER SQLERROR EXIT FAILURE\n"
            commandes += (
                f"CONNECT {cx['DB_USER']}/{cx['DB_PASSWORD']}"
                f"@{cx['BASE_URL']}:{cx['BASE_PORT']}/{cx['BASE_SERVICE_NAME']}\n"
                f'@"{chemin}"\nEXIT\n'
            )
            dossier_travail = cfg.get("chemins", "dossier_travail_sqlplus")
            duree_max = cfg.get_int("execution", "timeout_script_secondes") or None
            with open(fichier_sortie, "wb") as sortie:
                processus = subprocess.run(
                    [cfg.get("chemins", "sqlplus"), "-L", "/nolog"],
                    input=commandes.encode(locale.getpreferredencoding(False), errors="replace"),
                    stdout=sortie,
                    stderr=subprocess.STDOUT,
                    cwd=dossier_travail if os.path.isdir(dossier_travail) else None,
                    timeout=duree_max,
                )
            brut = Path(fichier_sortie).read_bytes()
            encodages = cfg.get_liste("execution", "encodages_sortie_sqlplus")
            messages = cfg.get_liste("execution", "messages_succes_sqlplus", separateur="|")
            reussi = sortie_sqlplus_reussie(brut, messages, encodages)
            if cfg.get_bool("execution", "arret_sur_erreur_sql") and processus.returncode != 0:
                reussi = False
            if not reussi:
                raise RuntimeError(
                    f"Procédure KO (code retour sqlplus {processus.returncode})\n"
                    + decoder_tolerant(brut, encodages)
                )
            self.bilan.append((nom, "OK", "-", "-"))
        except Exception as err:
            self.erreur(
                "<br>[ERROR] lancement du script : <b>" + ech(nom) + "</b><br>"
                + ech(err).replace("\n", "<br>") + "<br>"
            )
            self.bilan.append((nom, "KO", "-", "-"))
            self.copier_pour_debug()
        logging.info("Temps d'exécution du script '" + nom + "' : [" + formater_duree(time.time() - debut) + "]")

    def copier_pour_debug(self):
        dossier = self.cfg.get("chemins", "dossier_debug")
        if not dossier:
            return
        try:
            cible = os.path.join(dossier, os.path.basename(self.dossier_temp.name))
            shutil.copytree(self.dossier_temp.name, cible)
        except Exception as err:
            logging.warning("Copie de débogage impossible vers " + dossier + "\n" + str(err))

    # ------------------------------------------------------------------
    def extraire(self, ligne, numero):
        """
        Exécute une requête et écrit le fichier résultat en local.
        Peut tourner dans un fil d'exécution : ne touche à aucun état partagé.
        """
        cfg = self.cfg
        nom = ligne["nom"]
        res = {"nom": nom, "sortie": "", "chemin": "", "requete": "", "local": "-", "erreurs": []}
        debut = time.time()
        try:
            sortie = nom_horodate(ligne["sortie"], ligne["horodatage"]) if ligne["horodatage"] else ligne["sortie"]
            if not est_nom_simple(sortie):
                raise ValueError(f"Nom de fichier de sortie invalide : '{sortie}'")
            res["sortie"] = sortie
            extension = os.path.splitext(sortie)[1].lstrip(".").lower()
            res["chemin"] = os.path.join(self.dossier_sortie, sortie)
            sql = retirer_points_virgules(
                lire_sql(os.path.join(self.dossier_requetes, nom), cfg.get("execution", "encodage_sql_secours"))
            )
            message = (
                f"Lancement requête :: [{numero}/{self.nb_exports}] - Requête  {nom}"
                f" A enregistrer dans le fichier -> {sortie}"
            )
            print(message)
            logging.info("\n" + "=" * 70 + "\n" + message + "\n" + "=" * 70)

            if extension not in ("csv", "xlsx"):
                res["local"] = "KO"
                res["erreurs"].append(
                    "<br>Error  Requête  - <b>" + ech(nom) + "</b><br>Le fichier de sortie ne correspond "
                    "à aucun des formats attendus, 'csv|xlsx'.<br>"
                )
                return res

            lignes_par_lot = cfg.get_int("execution", "lignes_par_lot_csv")
            if extension == "csv" and lignes_par_lot > 0:
                nb = self._csv_par_lots(sql, res, lignes_par_lot)
            else:
                df = pd.read_sql(sql, self.moteur)
                res["requete"] = "OK"
                logging.info(f"Temps exécution requête {nom} : [" + formater_duree(time.time() - debut) + "]")
                debut_ecriture = time.time()
                res["local"] = "KO"
                convertir_colonnes_id(df, cfg.get("format_sortie", "prefixe_colonnes_id"))
                if extension == "csv":
                    self._ecrire_csv(df, res["chemin"], entete=True)
                else:
                    self._ecrire_excel(df, res["chemin"])
                nb = len(df)
                logging.info(
                    f"Temps enregistrement en local {sortie} : ["
                    + formater_duree(time.time() - debut_ecriture) + "]"
                )
            res["local"] = "OK"
            logging.info(
                f"=> Requête {nom} : {nb} ligne(s), {taille_lisible(res['chemin'])}, "
                f"temps total [{formater_duree(time.time() - debut)}]"
            )
        except Exception as err:
            if res["requete"] != "OK":
                res["requete"] = "KO"
                res["erreurs"].append("<br>Error  Requête  - <b>" + ech(nom) + "</b><br>" + ech(err) + "<br>")
            else:
                res["local"] = "KO"
                res["erreurs"].append(
                    "<br>[ERROR] Enregistrement du fichier  - <b>" + ech(nom) + "</b><br>" + ech(err) + "<br>"
                )
        return res

    def _csv_par_lots(self, sql, res, lignes_par_lot):
        """Lecture et écriture du CSV par lots, sans charger tout le résultat en mémoire."""
        fmt = self.cfg
        nb = 0
        premier = True
        with self.moteur.connect() as connexion:
            lots = pd.read_sql(sql, connexion, chunksize=lignes_par_lot)
            with open(res["chemin"], "w", encoding=fmt.get("format_sortie", "encodage_csv"), newline="") as f:
                for lot in lots:
                    res["requete"] = "OK"
                    convertir_colonnes_id(lot, fmt.get("format_sortie", "prefixe_colonnes_id"))
                    self._ecrire_csv(lot, f, entete=premier)
                    premier = False
                    nb += len(lot)
        res["requete"] = "OK"
        return nb

    def _ecrire_csv(self, df, cible, entete):
        fmt = self.cfg
        options = dict(
            index=False,
            header=entete,
            sep=fmt.get("format_sortie", "separateur_csv"),
            quoting=csv.QUOTE_NONNUMERIC,
            date_format=fmt.get("format_sortie", "format_date_csv"),
            float_format=fmt.get("format_sortie", "format_decimal_csv"),
        )
        if isinstance(cible, str):
            options["encoding"] = fmt.get("format_sortie", "encodage_csv")
        df.to_csv(cible, **options)

    def _ecrire_excel(self, df, chemin):
        fmt = self.cfg
        with pd.ExcelWriter(
            chemin,
            engine="xlsxwriter",
            date_format=fmt.get("format_sortie", "format_date_excel"),
            datetime_format=fmt.get("format_sortie", "format_datetime_excel"),
        ) as writer:
            df.to_excel(writer, sheet_name=fmt.get("format_sortie", "onglet_excel"), index=False)

    # ------------------------------------------------------------------
    def publier(self, res):
        """Dépose le fichier produit sur le Drive puis, si activé, sur le partage DataViz."""
        for message in res["erreurs"]:
            self.erreur(message)
        distant = "-"
        if res["local"] == "OK":
            if self.drive_sortie is not None:
                distant = "OK" if self._envoyer_sur_drive(res) else "KO"
            if self.cfg.get_bool("dataviz", "actif") and self.p.get("copiedataviz"):
                if not self._copier_dataviz(res):
                    distant = "KO"
                elif distant == "-":
                    distant = "OK"
        self.bilan.append((res["nom"], res["requete"] or "-", res["local"], distant))

    def _envoyer_sur_drive(self, res):
        tentatives = max(1, self.cfg.get_int("execution", "tentatives_upload"))
        pause = self.cfg.get_float("execution", "pause_upload_secondes")
        debut = time.time()
        logging.info(f"=> Upload vers le Drive : {res['sortie']} ( {taille_lisible(res['chemin'])} )")
        derniere_erreur = None
        for essai in range(1, tentatives + 1):
            try:
                print("Tentative d'upload N°", essai, "-", res["sortie"])
                self.drive_sortie.uploadFileToDrive(res["chemin"], res["sortie"], self.id_dossier_sortie, True)
                logging.info(f"Temps upload vers le Drive : {res['sortie']} [" + formater_duree(time.time() - debut) + "]")
                return True
            except Exception as err:
                derniere_erreur = err
                logging.warning(f"Upload {res['sortie']} : tentative {essai}/{tentatives} en échec\n{err}")
                if essai < tentatives:
                    time.sleep(pause * essai)
        self.erreur(
            "<br>[ERROR] Upload du fichier sur le drive - <b>" + ech(res["sortie"]) + "</b><br>"
            + ech(derniere_erreur) + "<br>"
        )
        return False

    def _copier_dataviz(self, res):
        cfg = self.cfg
        tentatives = max(1, cfg.get_int("dataviz", "tentatives"))
        pause = cfg.get_float("dataviz", "pause_secondes")
        cible = os.path.join(self.p["copiedataviz"], res["sortie"])
        derniere_erreur = None
        for essai in range(1, tentatives + 1):
            try:
                shutil.copy(res["chemin"], cible)
                logging.info(f"Copie vers le DataViz : {cible}")
                return True
            except Exception as err:
                derniere_erreur = err
                logging.warning(f"Copie DataViz {res['sortie']} : tentative {essai}/{tentatives} en échec\n{err}")
                if essai < tentatives:
                    time.sleep(pause * essai)
        message = (
            "<br>Copie du fichier sur le DataViz en échec - <b>" + ech(res["sortie"]) + "</b><br>"
            + ech(derniere_erreur) + "<br>"
        )
        if cfg.get_bool("dataviz", "bloquant"):
            self.erreur(message)
        else:
            self.avertir(message)
        return False

    # ------------------------------------------------------------------
    def envoyer_mail_fin(self):
        try:
            try:
                corps = Path(self.cfg.get_chemin("fichiers", "modele_mail_fin")).read_text(encoding="utf-8")
            except Exception as err:
                logging.warning("Modèle de mail illisible, mail minimal envoyé\n" + str(err))
                corps = "<html><body><!--TABLEAU--><!--AVERTISSEMENTS--><!--ERREURS--></body></html>"
            tableau = ""
            if self.bilan:
                tableau = pd.DataFrame(self.bilan, columns=COLONNES_BILAN).to_html(escape=True, index=False)
            avertissements = ""
            if self.avertissements:
                avertissements = "<p>Avertissement(s) sans incidence sur le statut :</p>" + "".join(self.avertissements)
            erreurs = ""
            objet = self.objet("objet_fin")
            if self.erreurs:
                objet = self.objet("objet_incident")
                erreurs = (
                    "<p>Une ou plusieurs erreur(s) a/ont été rencontrée(s) lors de l'exécution du script</p>"
                    + "".join(self.erreurs) + "<br>"
                )
            corps = (
                corps.replace("<!--TABLEAU-->", tableau)
                .replace("<!--AVERTISSEMENTS-->", avertissements)
                .replace("<!--ERREURS-->", erreurs)
            )
            self.mail.sendMail(self.destinataires, objet, corps, msgToCC=self.copie)
        except Exception as err:
            self.erreur("Envoi du mail de fin impossible.<br>" + ech(err) + "<br>")

    def alerter_expiration(self):
        try:
            texte = self.p.get("requestExpirationDate")
            if not texte:
                return
            echeance = analyser_date_expiration(texte)
            if echeance < self.debut:
                logging.info(f"Projet [{self.projet}] date d'expiration dépassée : {texte}")
                corps = (
                    "<html><body><p>Bonjour,</p>"
                    f"<p>les requêtes du projet <b>{ech(self.projet)}</b> ont été exécutées mais ont une date "
                    "d'expiration dépassant la date fixée dans le fichier de lancement "
                    f"<b>{echeance.strftime('%d/%m/%Y')}</b>.</p><p>Team RPA</p></body></html>"
                )
                self.mail.sendMail(self.destinataires, self.objet("objet_expiration"), corps, msgToCC=self.copie)
        except Exception as err:
            self.erreur("Erreur rencontrée dans l'envoi du mail de requêtes expirées.<br>" + ech(err) + "<br>")

    # ------------------------------------------------------------------
    def historiser(self, duree):
        """Ajoute la ligne d'exécution dans l'historique et dépose le log sur le Drive."""
        cfg = self.cfg
        try:
            onglet = cfg.get("ordonnanceur", "onglet_historique")
            classeur = cfg.get("ordonnanceur", "spreadsheet_id")
            drive = self.gdrive_cls(cfg.get("ordonnanceur", "dossier_drive_id"), token=self.jeton)
            nom_log = os.path.basename(self.fichier_log)
            id_exec = self.p.get("idExec")
            try:
                id_exec = int(float(id_exec))
            except (TypeError, ValueError):
                pass
            ligne = [
                id_exec,
                self.projet,
                self.debut.strftime(cfg.get("mail", "format_date")),
                duree,
                "KO" if self.erreurs else "OK",
                nom_log,
            ]
            print(ligne)
            from openpyxl.utils import get_column_letter

            derniere_colonne = get_column_letter(drive.get_SheetColumnCount(classeur, onglet))
            service = drive.getGheetService()
            resultat = service.spreadsheets().values().append(
                spreadsheetId=classeur,
                range=f"'{onglet}'!A:{derniere_colonne}",
                body={"values": [ligne]},
                valueInputOption="RAW",
                insertDataOption="INSERT_ROWS",
            ).execute()
            plage = resultat["updates"]["updatedRange"]
            numero = re.search(r"!\$?[A-Za-z]+\$?(\d+)", plage) or re.search(r"\w(\d+):\w\d+", plage)
            index_ligne = int(numero.group(1)) - 1
        except Exception as err:
            self.erreur("Mise à jour de l'historique d'exécution impossible.<br>" + ech(err) + "<br>")
            return

        try:
            configurations = drive.SetValuesGsheetToDataFrame(classeur, cfg.get("ordonnanceur", "onglet_configurations"))
            col_config = cfg.get("ordonnanceur", "col_data_config")
            col_logs = cfg.get("ordonnanceur", "col_data_drive_logs")
            dossier_logs = configurations.loc[
                configurations[col_config] == self.p.get("configBDD")
            ][col_logs].values[0]
            self._handler_log.flush()
            drive.uploadFileToDrive(self.fichier_log, folder_id=dossier_logs, override=True)

            formule = cfg.get("ordonnanceur", "formule_lien").format(
                url=cfg.get("ordonnanceur", "url_dossier_drive").format(id=dossier_logs), texte=nom_log
            )
            service.spreadsheets().batchUpdate(
                spreadsheetId=classeur,
                body={"requests": [{
                    "updateCells": {
                        "rows": [{"values": [{"userEnteredValue": {"formulaValue": formule}}]}],
                        "fields": "userEnteredValue",
                        "start": {
                            "sheetId": drive.get_SheetId(classeur, onglet),
                            "rowIndex": index_ligne,
                            "columnIndex": cfg.get_int("ordonnanceur", "colonne_lien_log"),
                        },
                    }
                }]},
            ).execute()
        except Exception as err:
            # Comme auparavant : le dépôt du log ne change pas le statut du projet.
            logging.error(f"ERROR Upload Log pour la configuration {self.p.get('configBDD')}\n{err}")
            print("ERROR Upload Log.", str(err))

    # ------------------------------------------------------------------
    def lancer(self):
        debut = time.time()
        self.preparer_dossiers()
        try:
            self.mail.demarrageRobot(self.nom_robot)
        except Exception as err:
            logging.warning("Mail de démarrage non envoyé\n" + str(err))
        print("-" * 70 + "\n", f"EXECUTION GENERIQUE REQUETES POUR {self.projet}\n", "-" * 70)
        print({cle: valeur for cle, valeur in self.p.items()})
        logging.info(f"Environnement : {self.cfg.get('env', 'environnement')} - paramètres : {self.p}")
        try:
            manquants = [
                cle for cle in ("ProjectName", "DownloadDossier_drive_id", "filenameLanceur", "configBDD")
                if not self.p.get(cle)
            ]
            if manquants:
                self.erreur("Paramètres obligatoires manquants : " + ", ".join(manquants) + "<br>")
                raise ArretTraitement()
            self.lire_connexion()
            self.creer_moteur()
            self.recuperer_fichiers()
            self.executer_lignes()
        except ArretTraitement:
            pass
        except Exception as err:
            self.erreur("<br>[ERROR] Erreur inattendue pendant le traitement<br>" + ech(err) + "<br>")

        duree = formater_duree(time.time() - debut)
        logging.info("Temps total de traitement des différents EXPORTS : [" + duree + "]")
        print("\n ----- Temps de traitement des différents EXPORTS ----- [", duree, "]\n")

        self.envoyer_mail_fin()
        self.alerter_expiration()
        self.historiser(duree)
        try:
            self.mail.finRobot(self.nom_robot)
        except Exception as err:
            logging.warning("Mail de fin de robot non envoyé\n" + str(err))

        logging.getLogger().removeHandler(self._handler_log)
        self._handler_log.close()
        try:
            self.dossier_temp.cleanup()
        except Exception:
            pass
        return 1 if self.erreurs else 0


def main(argv=None, bibliotheques=None, moteur=None):
    params, chemin_config = lire_arguments(argv)
    try:
        cfg = charger_config(chemin_config)
        gdrive_cls, mail_cls = bibliotheques or charger_bibliotheques(cfg)
        execution = Execution(cfg, params, gdrive_cls, mail_cls, moteur=moteur)
    except ErreurConfiguration as err:
        print("ERREUR DE CONFIGURATION :", err, file=sys.stderr)
        return 2
    code = execution.lancer()
    if execution.erreurs:
        texte = texte_brut("\n".join(execution.erreurs))
        print("Des erreurs ont eu lieu pendant l'exécution du script :\n" + texte, file=sys.stderr)
    return code


if __name__ == "__main__":
    sys.exit(main())
