# Script für das Erstellen einer Datenbank für das Projekt https://github.com/grasmax/piccat
# für die Analyse von Foto-Dateien an Hand von Kategorien mit torch und clip

CREATE SEQUENCE piccat_seq_run START WITH 1 INCREMENT BY 1;
# SELECT NEXT VALUE FOR piccat_seq_run;
CREATE SEQUENCE piccat_seq_category START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE piccat_seq_folder START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE piccat_seq_file START WITH 1 INCREMENT BY 1;


DROP TABLE piccat_tab_category;
CREATE TABLE `piccat_tab_category` (
	`seqCat` INT(11) NULL DEFAULT NULL COMMENT 'von piccat_seq_categroy generierter Wert',
	`sAiText` VARCHAR(100) NULL DEFAULT NULL COMMENT 'englische Wortgruppe oder Satz, der den Bildinhalt beschreibt' COLLATE 'utf8mb4_general_ci',
	`sUserText` VARCHAR(100) NULL DEFAULT NULL COMMENT 'Text, der an der Oberfläche zur Auswahl angeboten wird' COLLATE 'utf8mb4_general_ci'
)
COMMENT='Speichert alle Kategorien, gegen die die Bildinhalte vergleichen werden'
COLLATE='utf8mb4_general_ci'
ENGINE=INNODB
;
ALTER TABLE piccat_tab_category ADD PRIMARY KEY (seqCat);

DROP TABLE piccat_tab_confidence;
CREATE TABLE `piccat_tab_confidence` (
	`seqRun` INT(11) NOT NULL COMMENT 'Verweis auf den Lauf',
	`seqFile` INT(11) NOT NULL COMMENT 'Verweis auf eine Datei',
	`seqCategory` INT(11) NOT NULL COMMENT 'Verweis auf eine Kategorie',
	`seqFolder` INT(11) NOT NULL COMMENT 'Verweis auf ein Verzeichnis, wird beim Löschen benutzt',	
	`iConfidence` INT(11) NULL DEFAULT NULL COMMENT 'Wahrscheinlichkeit in Prozent, dass das Bild dieser Kategorie angehört'
)
COMMENT='Speichert alle Analyseergebnisse'
COLLATE='utf8mb4_general_ci'
ENGINE=InnoDB
;
ALTER TABLE piccat_tab_confidence ADD PRIMARY KEY (seqFile,seqCategory);
ALTER TABLE piccat_tab_confidence ADD INDEX (seqCategory);
ALTER TABLE piccat_tab_confidence ADD INDEX (seqFolder);
ALTER TABLE piccat_tab_confidence ADD INDEX (seqRun);


DROP TABLE piccat_tab_file;
CREATE TABLE `piccat_tab_file` (
	`seqFile` INT(11) NOT NULL COMMENT 'von piccat_seq_file gelesener Wert',
	`sName` VARCHAR(100) NOT NULL COLLATE 'utf8mb4_general_ci',
	`seqFolder` INT(11) NOT NULL, 
   `seqRun` INT(11) NULL DEFAULT NULL,
	`dtExif` DATETIME NULL DEFAULT NULL COMMENT 'wenn gefunden, dann Aufnahmedatum' COLLATE 'utf8mb4_general_ci'
)
COMMENT='Speichert alle gefundenen Dateien'
COLLATE='utf8mb4_general_ci'
ENGINE=InnoDB
;
ALTER TABLE piccat_tab_file ADD PRIMARY KEY (seqFile);
ALTER TABLE piccat_tab_file ADD INDEX (seqFolder);
ALTER TABLE piccat_tab_file ADD INDEX (seqRun);


DROP TABLE piccat_tab_folder;
CREATE TABLE `piccat_tab_folder` (
	`seqFolder` INT(11) NULL DEFAULT NULL COMMENT 'von piccat_seq_folder gelesener Wert',
	`sName` VARCHAR(500) NULL DEFAULT NULL COLLATE 'utf8mb4_general_ci',
	`seqRun` INT(11) NULL DEFAULT NULL COMMENT 'Verweis auf den Lauf' COLLATE 'utf8mb4_general_ci'
)
COMMENT='Speichert alle Verzeichnisse, in denen Bilddateien gefunden wurden'
COLLATE='utf8mb4_general_ci'
ENGINE=InnoDB
;
ALTER TABLE piccat_tab_folder ADD PRIMARY KEY (seqFolder);
ALTER TABLE piccat_tab_folder ADD INDEX (seqRun);

DROP TABLE piccat_tab_run;
CREATE TABLE `piccat_tab_run` (
 	`seqRun` INT(11) NULL DEFAULT NULL COMMENT 'von piccat_seq_run generierter Wert',
 	`tBeg` DATETIME NULL DEFAULT NULL,
 	`tEnd` DATETIME NULL DEFAULT NULL,
	`sModel` VARCHAR(50) NULL DEFAULT NULL COMMENT 'Clip-Modell' COLLATE 'utf8mb4_general_ci',
	`dSrvMin` DOUBLE NULL DEFAULT NULL COMMENT 'Schnellster Serverruf für 16er Bündel',
	`dSrvMax` DOUBLE NULL DEFAULT NULL COMMENT 'Langsamster Serverruf für 16er Bündel',
	`dAna` DOUBLE NULL DEFAULT NULL COMMENT 'Gesamtdauer aller Serverrufe',
	`dDb` DOUBLE NULL DEFAULT NULL COMMENT 'Gesamtdauer Datenbank-Insert/-Commit'
 )
 COMMENT='Speichert alle Laeufe'
 COLLATE='utf8mb4_general_ci'
 ENGINE=InnoDB
;
ALTER TABLE piccat_tab_run ADD PRIMARY KEY (seqRun);



-- delete  FROM piccat_tab_category;
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category, "Gesicht", "facial expression");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Mensch", "Individual people or groups of people");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Architekturfragment", "a fragment of architecture");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Gebäude", "A fragment of a building structure");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Straßenpflaster", "Paved paths or streets");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Strand", "Beach at the ocean");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Himmel", "Sky with or without clouds");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Schiffe", "Sailing ships, sailboats and steamships");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Altar", "altar");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Treppe", "stairs");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Blüte", "blossom");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Blumenstrauß", "bouquet of flowers");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Landschaft", "landscape photography");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Wasser", "water or lake");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Dach", "roof");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Fenster", "window");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Ikebana", "ikebana flower arrangement");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Pflanze an Mauer", "plant growing on a wall");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Tiere", "living animal but not a cat and not a dog");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Schmetterlinge", "butterfly");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Katzen", "cat");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Hunde", "dog");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Tische und Stühle", "tables and chairs");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Dekoration", "decoration");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Flaschen und Gläser", "bottles and glasses");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Speisen und Getränke", "food and drinks");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Stillleben", "still life photography");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Wegweiser", "signpost");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Weihnachtsfest", "christmas celebration");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Inneneinrichtung", "Interior decoration");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Kirche", "a photo of a church building, cathedral or chapel");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Landkarten und Wetterkarten", "Maps and weather maps");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Burg/Schloss", "a medieval castle or a royal palace architecture");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Dokument", "a screenshot, scan, or photo of a document");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Skulptur", "A sculpture or sculpture");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Straße", "a street in a city");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Menschen vor Kamera", "People looking into the camera");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Pflanzen im Garten", "Plants in the garden");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Modelle von Schiffen", "scale model ship, miniature boat, nautical model kit, a photo of a small ship model");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Menschen auf Weg", "People on a path in the forest or park");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Menschen auf Straße", "People on a city street");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Frau, blond", "Woman with blonde hair");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Minion", "Minion character, yellow Minion figure, Despicable Me character");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Baustelle", "Construction site, building site under construction, roadworks");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Elektroinstallation", "Electrical installation, electrical wiring, fuse box, electrical cables	CLIP");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "kaputtes Auto", "Wrecked car, damaged vehicle, car accident, crashed car");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Früchte", "Fresh fruits, assortment of fruits, bowl of fruit");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Uhren", "Wristwatch, collection of watches, close-up of a clock");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Grill", "Outdoor barbecue grill, BBQ grill, charcoal grill");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Bienen", "beekeepers, honeybees, bees on flowers, bumblebees");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Pilze", "Wild mushrooms, fungi in the forest, toadstools");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Schneebedeckte Berge", "Snow-capped mountains, snowy mountain peaks, winter mountain landscape");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Screenshots", "Computer screenshot, digital screen capture, user interface screenshot");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Katze mit Maus", "cat with mouse in mouth");
-- INSERT INTO piccat_tab_category  (seqCat, sUserText, sAiText) VALUES ( NEXT VALUE FOR piccat_seq_category,   "Sonstiges", "a photo of something else");
-- 
-- Stand bis 16.10.2026
-- INSERT INTO `piccat_tab_category` VALUES (2, 'facial expression', 'Gesicht');
-- INSERT INTO `piccat_tab_category` VALUES (3, 'Individual people or groups of people', 'Mensch');
-- INSERT INTO `piccat_tab_category` VALUES (4, 'a fragment of architecture', 'Architekturfragment');
-- INSERT INTO `piccat_tab_category` VALUES (5, 'A fragment of a building structure', 'Gebäude');
-- INSERT INTO `piccat_tab_category` VALUES (6, 'Paved paths or streets', 'Straßenpflaster');
-- INSERT INTO `piccat_tab_category` VALUES (7, 'Beach at the ocean', 'Strand');
-- INSERT INTO `piccat_tab_category` VALUES (8, 'Sky with or without clouds', 'Himmel');
-- INSERT INTO `piccat_tab_category` VALUES (9, 'Sailing ships, sailboats and steamships', 'Schiffe');
-- INSERT INTO `piccat_tab_category` VALUES (10, 'altar', 'Altar');
-- INSERT INTO `piccat_tab_category` VALUES (11, 'stairs', 'Treppe');
-- INSERT INTO `piccat_tab_category` VALUES (12, 'blossom', 'Blüte');
-- INSERT INTO `piccat_tab_category` VALUES (13, 'bouquet of flowers', 'Blumenstrauß');
-- INSERT INTO `piccat_tab_category` VALUES (14, 'landscape photography', 'Landschaft');
-- INSERT INTO `piccat_tab_category` VALUES (15, 'water or lake', 'Wasser');
-- INSERT INTO `piccat_tab_category` VALUES (16, 'roof', 'Dach');
-- INSERT INTO `piccat_tab_category` VALUES (17, 'window', 'Fenster');
-- INSERT INTO `piccat_tab_category` VALUES (18, 'ikebana flower arrangement', 'Ikebana');
-- INSERT INTO `piccat_tab_category` VALUES (19, 'plant growing on a wall', 'Pflanze an Mauer');
-- INSERT INTO `piccat_tab_category` VALUES (20, 'living animal but not a cat and not a dog', 'Tiere');
-- INSERT INTO `piccat_tab_category` VALUES (21, 'butterfly', 'Schmetterlinge');
-- INSERT INTO `piccat_tab_category` VALUES (22, 'cat', 'Katzen');
-- INSERT INTO `piccat_tab_category` VALUES (23, 'dog', 'Hunde');
-- INSERT INTO `piccat_tab_category` VALUES (24, 'tables and chairs', 'Tische und Stühle');
-- INSERT INTO `piccat_tab_category` VALUES (25, 'decoration', 'Dekoration');
-- INSERT INTO `piccat_tab_category` VALUES (26, 'bottles and glasses', 'Flaschen und Gläser');
-- INSERT INTO `piccat_tab_category` VALUES (27, 'food and drinks', 'Speisen und Getränke');
-- INSERT INTO `piccat_tab_category` VALUES (28, 'still life photography', 'Stillleben');
-- INSERT INTO `piccat_tab_category` VALUES (29, 'signpost', 'Wegweiser');
-- INSERT INTO `piccat_tab_category` VALUES (30, 'christmas celebration', 'Weihnachtsfest');
-- INSERT INTO `piccat_tab_category` VALUES (31, 'Interior decoration', 'Inneneinrichtung');
-- INSERT INTO `piccat_tab_category` VALUES (32, 'a photo of a church building, cathedral or chapel', 'Kirche');
-- INSERT INTO `piccat_tab_category` VALUES (33, 'Maps and weather maps', 'Landkarten und Wetterkarten');
-- INSERT INTO `piccat_tab_category` VALUES (34, 'a medieval castle or a royal palace architecture', 'Burg/Schloss');
-- INSERT INTO `piccat_tab_category` VALUES (35, 'a screenshot, scan, or photo of a document', 'Dokument');
-- INSERT INTO `piccat_tab_category` VALUES (36, 'A sculpture or sculpture', 'Skulptur');
-- INSERT INTO `piccat_tab_category` VALUES (37, 'a street in a city', 'Straße');
-- INSERT INTO `piccat_tab_category` VALUES (38, 'People looking into the camera', 'Menschen vor Kamera');
-- INSERT INTO `piccat_tab_category` VALUES (39, 'Plants in the garden', 'Pflanzen im Garten');
-- INSERT INTO `piccat_tab_category` VALUES (40, 'scale model ship, miniature boat, nautical model kit, a photo of a small ship model', 'Modelle von Schiffen');
-- INSERT INTO `piccat_tab_category` VALUES (41, 'People on a path in the forest or park', 'Menschen auf Weg');
-- INSERT INTO `piccat_tab_category` VALUES (42, 'People on a city street', 'Menschen auf Straße');
-- INSERT INTO `piccat_tab_category` VALUES (43, 'Woman with blonde hair', 'Frau, blond');
-- INSERT INTO `piccat_tab_category` VALUES (44, 'Minion character, yellow Minion figure, Despicable Me character', 'Minion');
-- INSERT INTO `piccat_tab_category` VALUES (45, 'Construction site, building site under construction, roadworks', 'Baustelle');
-- INSERT INTO `piccat_tab_category` VALUES (46, 'Electrical installation, electrical wiring, fuse box, electrical cables	CLIP', 'Elektroinstallation');
-- INSERT INTO `piccat_tab_category` VALUES (47, 'Wrecked car, damaged vehicle, car accident, crashed car', 'kaputtes Auto');
-- INSERT INTO `piccat_tab_category` VALUES (48, 'Fresh fruits, assortment of fruits, bowl of fruit', 'Früchte');
-- INSERT INTO `piccat_tab_category` VALUES (49, 'Wristwatch, collection of watches, close-up of a clock', 'Uhren');
-- INSERT INTO `piccat_tab_category` VALUES (50, 'Outdoor barbecue grill, BBQ grill, charcoal grill', 'Grill');
-- INSERT INTO `piccat_tab_category` VALUES (51, 'beekeepers, honeybees, bees on flowers, bumblebees', 'Bienen');
-- INSERT INTO `piccat_tab_category` VALUES (52, 'Wild mushrooms, fungi in the forest, toadstools', 'Pilze');
-- INSERT INTO `piccat_tab_category` VALUES (53, 'Snow-capped mountains, snowy mountain peaks, winter mountain landscape', 'Schneebedeckte Berge');
-- INSERT INTO `piccat_tab_category` VALUES (54, 'Computer screenshot, digital screen capture, user interface screenshot', 'Screenshots');
-- INSERT INTO `piccat_tab_category` VALUES (55, 'cat with mouse in mouth', 'Katze mit Maus');
-- INSERT INTO `piccat_tab_category` VALUES (56, 'a photo of something else', 'Sonstiges');
-- 
-- Stand ab 17.10.2026
delete  FROM piccat_tab_category;
INSERT INTO piccat_tab_category (seqCat, sAiText, sUserText) VALUES
(2, 'A close-up of a human facial expression, emotions on a face', 'Gesicht'),
(3, 'A photo of a person or a group of people, portraits and candid shots', 'Mensch'),
(4, 'A photo of an architectural detail, close-up of a building part', 'Architekturfragment'),
(5, 'A photo of a building structure, exterior of a house or facility', 'Gebäude'),
(6, 'A photo of paved paths, cobblestone streets, brick pavement', 'Straßenpflaster'),
(7, 'A scenic view of a beach at the ocean, sandy shore and waves', 'Strand'),
(8, 'A photo of the sky with or without clouds, blue sky, overcast sky', 'Himmel'),
(9, 'A photo of sailing ships, sailboats, steamships, yachts or boats on water', 'Schiffe'),
(10, 'A photo of a church altar, religious altar inside a sanctuary', 'Altar'),
(11, 'A photo of stairs, staircase, steps indoor or outdoor', 'Treppe'),
(12, 'A close-up of a flower blossom, single blooming flower petal', 'Blüte'),
(13, 'A photo of a bouquet of flowers, arranged floral gift', 'Blumenstrauß'),
(14, 'A scenic view of a landscape, nature scenery with fields, mountains or trees', 'Landschaft'),
(15, 'A photo of water, a lake, river, pond or water surface', 'Wasser'),
(16, 'A photo of a roof, house rooftop, tiles on a roof', 'Dach'),
(17, 'A close-up of a window, window frame, house glass window', 'Fenster'),
(18, 'A photo of an ikebana flower arrangement, traditional Japanese floral art', 'Ikebana'),
(19, 'A photo of a plant growing on a wall, ivy or vines climbing a brick wall', 'Pflanze an Mauer'),
(20, 'A photo of a wild animal, mammal, bird, reptile, or wildlife in nature', 'Tiere'),
(21, 'A close-up of a butterfly, insect with colorful wings', 'Schmetterlinge'),
(22, 'A photo of a cat, domestic feline, kitten', 'Katzen'),
(23, 'A photo of a dog, domestic canine, puppy', 'Hunde'),
(24, 'A photo of tables and chairs, dining set, outdoor or indoor furniture', 'Tische und Stühle'),
(25, 'A photo of decoration, festive ornaments, decorative items', 'Dekoration'),
(26, 'A photo of bottles and glasses, drinking glassware, beverage containers', 'Flaschen und Gläser'),
(27, 'A photo of food and drinks, served meal, delicious dishes, plates of food', 'Speisen und Getränke'),
(28, 'A photo of a still life composition, objects artistically arranged on a table', 'Stillleben'),


(30, 'A photo of a christmas celebration, christmas tree, ornaments, festive holiday', 'Weihnachtsfest'),
(31, 'A photo of interior decoration, living room design, indoor home staging', 'Inneneinrichtung'),
(32, 'A photo of a church building, historical cathedral, old chapel', 'Kirche'),
(33, 'A photo of maps, geographic maps, terrain maps or weather maps', 'Landkarten und Wetterkarten'),
(34, 'A photo of a medieval castle, royal palace architecture, fortress', 'Burg/Schloss'),
(35, 'A screenshot, scan, or photo of a document, text paper, letter, invoice', 'Dokument'),
(36, 'A photo of a statue, sculpture, carved figure or art monument', 'Skulptur'),
(37, 'A photo of a street in a city, urban road with sidewalks', 'Straße'),
(38, 'A photo of people looking directly into the camera, group portrait', 'Menschen vor Kamera'),
(39, 'A photo of plants in the garden, backyard flora, cultivated greenery', 'Pflanzen im Garten'),
(40, 'A photo of a scale model ship, miniature boat', 'Modelle von Schiffen'),
(41, 'A photo of people walking on a path in the forest or a park trail', 'Menschen auf Weg'),
(42, 'A photo of people on a city street, crowded sidewalk, pedestrians in town', 'Menschen auf Straße'),
(43, 'A portrait photo of a woman with blonde hair', 'Frau, blond'),
(44, 'A photo of a Minion character, yellow Minion figure', 'Minion'),
(45, 'A photo of a construction site, building site under construction, roadworks', 'Baustelle'),
(46, 'A photo of an electrical installation, electrical wiring, fuse box, cables', 'Elektroinstallation'),
(47, 'A photo of a wrecked car, damaged vehicle, car accident, crashed car', 'kaputtes Auto'),
(48, 'A photo of fresh fruits, assortment of fruits, bowl of fruit', 'Früchte'),
(49, 'A close-up of a wristwatch, collection of watches, close-up of a clock', 'Uhren'),
(50, 'A photo of an outdoor barbecue grill, BBQ grill, charcoal grill', 'Grill'),
(51, 'A close-up of beekeepers, honeybees, bees on flowers, bumblebees', 'Bienen'),
(52, 'A photo of wild mushrooms, fungi in the forest', 'Pilze'),
(53, 'A scenic view of snow-capped mountains, snowy peaks, winter landscape', 'Schneebedeckte Berge'),
(54, 'A computer screenshot, digital screen capture, user interface screenshot', 'Screenshots'),
(55, 'A photo of a cat with a mouse in its mouth', 'Katze mit Maus'),

(56, 'A photo of wooden or metal hiking trail directional signs on a post in nature', 'Wegweiser'),
(57, 'A photo of a traffic sign or road sign on a street', 'Straßenschild')

;

--(56, 'A photo of miscellaneous objects, uncategorized item, abstract view', 'Sonstiges'

-- Änderungen dauerhaft speichern
COMMIT;



DROP table piccat_tab_log;
CREATE TABLE `piccat_tab_log` (
	`tLog` DATETIME(6) NULL DEFAULT NULL COMMENT 'Log-Zeitpunkt',
	`eTyp` VARCHAR(20) NULL DEFAULT NULL COMMENT 'Info oder Fehler' COLLATE 'utf8mb4_general_ci',
	`sText` VARCHAR(250) NULL DEFAULT NULL COMMENT 'Fehler oder Infotext' COLLATE 'utf8mb4_general_ci'
)
COMMENT='Tabelle speichert alle Info und Fehler beim Holen und Speichern der Solarprognose'
COLLATE='utf8mb4_general_ci'
ENGINE=InnoDB
;
ALTER TABLE `piccat_tab_log` MODIFY `tLog` DATETIME(6) NOT NULL;


# Verzeichnisse, Dateien und Konfidenzen lesen
#SELECT fold.sName, f.sName, f.seqFile, f.seqRun, count(c.seqFile)
#FROM piccat_tab_file f
#INNER JOIN piccat_tab_folder fold on fold.seqFolder = f.seqFolder
#LEFT join piccat_tab_confidence c ON  c.seqFile = f.seqFile 
#WHERE f.seqFolder = 4 GROUP BY f.seqFile;

#Achtung! Nur löschen, wenn neue Bilddateien dazugekommen sind:
DELETE  FROM piccat_tab_folder; # WHERE seqRun > 3;
delete  FROM piccat_tab_file; #WHERE seqRun > 3;


delete  FROM piccat_tab_log;

delete  FROM piccat_tab_run;  #WHERE seqRun > 3;
delete  FROM piccat_tab_confidence; #WHERE seqRun > 3;

ALTER SEQUENCE piccat_seq_run RESTART WITH 1;
ALTER SEQUENCE piccat_seq_file RESTART WITH 1 CACHE 1000;
ALTER SEQUENCE piccat_seq_folder RESTART WITH 1 CACHE 1000;
ALTER SEQUENCE piccat_seq_category RESTART WITH 1;

SELECT * FROM piccat_tab_category;

SELECT * FROM piccat_tab_run ;

SELECT seqFolder, COUNT(*) FROM piccat_tab_file GROUP BY seqFolder 
SELECT COUNT(*) FROM piccat_tab_file
SELECT * from piccat_tab_confidence

SELECT * FROM piccat_tab_folder fo WHERE fo.seqRun =6;
SELECT * FROM piccat_tab_folder fo WHERE fo.seqFolder IN (3332,3333)
SELECT fo.seqRun, count(*) FROM piccat_tab_folder fo GROUP BY fo.seqRun;

SELECT seqFolder, COUNT(*) FROM piccat_tab_file fi WHERE fi.seqRun=7 GROUP BY seqFolder fi.seqFolder=6058;
SELECT * FROM piccat_tab_confidence con WHERE con.seqRun=6  AND con.seqFolder=6058 ORDER BY con.seqRun, con.seqFolder,con.seqFile, con.iConfidence desc;

SELECT 'files', COUNT(*) FROM piccat_tab_file f WHERE f.seqRun=6
UNION
SELECT 'confis', COUNT(*) FROM piccat_tab_confidence c WHERE c.seqRun=6;# WHERE iConfidence > 96;

SELECT DATE_FORMAT(tLog, '%Y-%m-%d %H:%i:%s.%f') AS tLog, sText FROM piccat_tab_log ORDER BY tlog DESC;

INSERT INTO piccat_tab_log (tLog, eTyp, sText) VALUES (NOW(6), 'test', 'mikrosekunden-check');
SELECT tLog, DATE_FORMAT(tLog, '%f') FROM piccat_tab_log WHERE sText = 'mikrosekunden-check';

SELECT @@GLOBAL.sql_mode;

SELECT fo.seqFolder, fi.seqFile, fo.sName ||'\\' || fi.sName AS sFile , c.iConfidence FROM piccat_tab_confidence c
JOIN piccat_tab_folder fo on fo.seqFolder = c.seqFolder
JOIN piccat_tab_file fi on fi.seqFile = c.seqFile
where c.seqCategory  IN (4,10) 
order BY c.iConfidence DESC;

select COUNT(c.seqCategory) AS Anzahl, c.iConfidence, cat.sUserText AS Text, cat.seqCat AS seqCat, cat.sAiText AS AiText  FROM piccat_tab_confidence c 
JOIN piccat_tab_category cat ON cat.seqCat = c.seqCategory
GROUP BY c.seqCategory, c.iConfidence
ORDER BY cat.sUserText, c.iConfidence DESC ;


SHOW PROCESSLIST;

SHOW CREATE TABLE piccat_tab_confidence;

SHOW VARIABLES LIKE 'innodb_buffer_pool_size';
SHOW STATUS LIKE 'Innodb_buffer_pool_pages_free';

SELECT NEXT VALUE FOR piccat_seq_file FROM seq_1_to_16;
SELECT NEXT VALUE FOR piccat_seq_file;


SELECT * FROM piccat_tab_folder;
SELECT * FROM piccat_tab_file;
SELECT * FROM piccat_tab_confidence con WHERE con.seqFile=802 ;
SELECT
                       fo.seqFolder AS seqFo,
                       fi.seqFile AS seqFi,
                       fo.sName,
                       fi.sName,
								 CONCAT(fo.sName, '\\', fi.sName) AS xx,
                       c.iConfidence AS Confi
                   FROM piccat.piccat_tab_confidence c
                   JOIN piccat.piccat_tab_folder fo ON fo.seqFolder = c.seqFolder
                   JOIN piccat.piccat_tab_file fi ON fi.seqFile = c.seqFile
                   WHERE c.seqCategory in (8)
                   ORDER BY c.iConfidence DESC;