# Moteur d'exécution des requêtes (lanceur central)

Version 2.0 du moteur : même fonctionnement vu de l'ordonnanceur et de Rundeck,
mais plus aucune valeur codée en dur, des erreurs mieux détectées et des
réglages de performance dans le fichier de configuration.

**Cette version n'a pas encore tourné contre Oracle, Google Drive ni sqlplus.**
Elle a été testée sur un poste sans accès à la base, avec une base SQLite et
des doublures du Drive et des mails. Voir « Première mise en service ».

## Fichiers

| Fichier | Rôle |
| --- | --- |
| `CapAppro_CENTRAL.py` | Lit l'ordonnanceur et lance un traitement par projet actif. C'est lui que Rundeck appelle. |
| `CapAppro_GENERIQUE_EXECUTION.py` | Traite un projet : télécharge le lanceur et les SQL, exécute, dépose les résultats, envoie le mail, écrit l'historique. |
| `capappro_config.py` | Lecture de la configuration, commune aux deux scripts. |
| `config_lanceur_central.ini` | **Toutes** les valeurs d'exploitation : chemins, identifiants Drive, mails, colonnes, formats, réglages. |
| `config_connexions.ini` | Hôtes, utilisateurs et mots de passe des bases. **Non versionné** : à créer depuis `config_connexions.ini.example`. |
| `modele_mail_fin.html` | Gabarit du mail de fin de traitement. |
| `inventorier_requetes.py` | Inventaire local des requêtes actives (indépendant du moteur). |
| `tests/` | Tests automatiques et doublures des bibliothèques `gdrive` et `gmail`. |

## Première mise en service

Sur le poste d'exploitation, dans le dossier des scripts :

1. Récupérer les fichiers de ce dossier (les deux `.py` du moteur, `capappro_config.py`,
   `config_lanceur_central.ini`, `modele_mail_fin.html`).
2. Créer `config_connexions.ini` à partir de `config_connexions.ini.example` et y reporter
   les sections `[config_oracle_...]` de l'ancien `config_lanceur_central.ini`.
   L'ancien `.ini` ne contenait que ces sections : il est remplacé par le nouveau.
3. Relire la section `[chemins]` du `.ini`. Les valeurs reprennent celles qui étaient
   dans les scripts (`C:\RPA\CapAppro\04-TestCentral`, client Oracle 12.2).
4. Lancer un seul projet peu sensible avant de remettre la planification :

   ```powershell
   $env:RD_OPTION_IDEXEC = "12"
   py CapAppro_CENTRAL.py
   ```

5. Comparer un fichier produit avec celui de la veille, puis vérifier le mail de fin,
   la ligne ajoutée dans `HistoExec` et le lien vers le log.

Le `.ini` est cherché à côté des scripts. Pour le placer ailleurs, renseigner la
variable d'environnement `CAPAPPRO_CONFIG` avec son chemin complet.

## Ce qui change de comportement

- **Copie DataViz désactivée** (`[dataviz] actif = non`). La colonne `Copiedataviz` de
  l'ordonnanceur est ignorée. Seul le projet 12 (ExportOralceLaPosteImmo) l'utilisait
  encore. Pour la rétablir : `actif = oui`. Elle est alors retentée, et un échec devient
  un avertissement dans le mail au lieu d'un KO (`bloquant = non`).
- **Points-virgules** : ils sont toujours retirés des requêtes, sauf à l'intérieur d'une
  chaîne `'...'`, où ils étaient auparavant supprimés à tort.
- **Encodage des SQL** : UTF-8 (avec ou sans BOM) ou UTF-16, sinon `encodage_sql_secours`.
  La bibliothèque `magic` et la copie vers `C:\Temp\temp.txt` ne sont plus utilisées.
- **Scripts de procédure** : sqlplus est appelé directement, sans fichier `.bat`. Le mot de
  passe passe par l'entrée standard et n'est plus écrit sur disque. Le critère de succès est
  inchangé (présence du message « terminée avec succès »).
- **Mot de passe** : il n'est plus affiché dans la sortie ni dans les logs.
- **Lancement des projets** : sans shell, avec `argparse` à la place de `fire`. Un nom de
  projet contenant des guillemets ne casse plus la commande.
- **Contrôles du lanceur central** : une cellule obligatoire vide est maintenant détectée
  avant le lancement, et un code retour différent de 0 est toujours compté comme un échec.
- **Date d'expiration** : `01/12/2025` est lu comme le 1er décembre (et non le 12 janvier).
- **Fin de traitement** : le mail de fin et la ligne d'historique sont écrits même si la
  configuration ou la connexion échoue.
- **Excel** : une erreur d'écriture d'un fichier `.xlsx` est maintenant signalée ; elle était
  ignorée et le fichier marqué OK.
- **Noms de fichiers** : dans le classeur lanceur, un nom de requête ou de fichier de sortie
  contenant un dossier, `..`, un guillemet ou un caractère interdit par Windows est refusé.
  La ligne est ignorée et signalée dans le mail. Espaces, accents et parenthèses restent admis.
- **Mails** : les noms et messages d'erreur insérés dans les mails sont échappés ; un texte
  contenant `<` ou `&` s'affiche tel quel au lieu d'être interprété comme du HTML.
- **Statut** : `KO` au lieu de `K0` (avec un zéro) pour un upload en échec.
- **Dépendances retirées** : `fire`, `python-magic`, `pylibrary`.

Le format des fichiers CSV et Excel produits est inchangé.

## Réglages de performance

Tous dans `[execution]`. Les valeurs livrées reproduisent le fonctionnement séquentiel
actuel, sauf `arraysize`.

| Clé | Livré | Effet |
| --- | --- | --- |
| `arraysize` | 5000 (avant : 1000) | Lignes ramenées d'Oracle par aller-retour réseau. |
| `requetes_paralleles` | 1 | Exports exécutés en même temps dans un projet. Les lignes `script` restent séquentielles : les exports placés avant un script finissent avant lui. |
| `projets_paralleles` | 1 | Projets lancés en même temps par le lanceur central. |
| `lignes_par_lot_csv` | 0 | Écriture du CSV par lots, pour les exports trop gros pour la mémoire. Voir l'avertissement dans le `.ini`. |
| `timeout_projet_secondes` | 0 | Durée maximale d'un projet ; 0 = sans limite. |
| `timeout_script_secondes` | 0 | Durée maximale d'un script sqlplus. |
| `tentatives_upload`, `pause_upload_secondes` | 3, 5 | Nouvelles tentatives d'upload Drive, avec une pause croissante. |

Augmenter le parallélisme multiplie d'autant les sessions ouvertes sur Oracle : à faire
valider par le DBA, en commençant par `requetes_paralleles = 2` ou `3` sur un projet.

Chaque log indique maintenant, par requête, le nombre de lignes, la taille du fichier et
les temps d'exécution, d'écriture et d'upload : c'est la base pour choisir quoi régler.

## Tests

```powershell
python -m pip install pytest lxml pandas SQLAlchemy openpyxl XlsxWriter python-dateutil
python -m pytest scripts/tests
```

Les tests couvrent la configuration, le nettoyage des SQL, les encodages, l'export CSV et
Excel, les modes parallèle et par lots, les reprises d'upload, la copie DataViz, l'alerte
d'expiration, les scripts de procédure (avec un faux sqlplus) et le lanceur central
jusqu'au sous-processus.

Pour essayer le moteur sans Oracle, une configuration de `TYPE = SQLITE` est acceptée :
`BASE_SERVICE_NAME` est alors le chemin du fichier SQLite.

## Non fait

- Migration de `cx_Oracle` vers `python-oracledb`.
- Purge automatique des anciens dossiers de téléchargement et de logs.
- Mise à jour du `README.md` de la racine, qui indique encore que le moteur n'est pas fourni.
