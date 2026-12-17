# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

if User.where(email: "admin@admin.com").blank?
  User.create!(email: "admin@admin.com", password: "password", password_confirmation: "password", role: :admin)
end

# ===== ACADEMIC FIELDS (8) =====
academic_fields_data = [
  { slug: "langues",  name: "Langues",                       position: 1 },
  { slug: "geo",       name: "Géographie & territoires",       position: 2 },
  { slug: "socio",     name: "Sociologie",                     position: 3 },
  { slug: "lettres",   name: "Lettres",                        position: 4 },
  { slug: "psycho",    name: "Psychologie",                    position: 5 },
  { slug: "philo",     name: "Philosophie",                    position: 6 },
  { slug: "histoire",  name: "Histoire",                       position: 7 },
  { slug: "edu",       name: "Sciences de l'éducation",        position: 8 }
]
academic_fields_data.each do |attrs|
  AcademicField.find_or_create_by!(slug: attrs[:slug]) { |f| f.assign_attributes(attrs) }
end
puts "✓ #{AcademicField.count} academic fields"

# ===== SKILLS (12) =====
# situation: the sentence shown to the candidate at the skills step, never the skill name.
skills_data = [
  { slug: "langues_etrangeres",   name: "Langues étrangères",            position: 1,  situation: "Échanger par écrit avec un partenaire dans une autre langue." },
  { slug: "communication_ecrite", name: "Communication écrite",          position: 2,  situation: "Rédiger un compte rendu clair après une réunion." },
  { slug: "communication_orale",  name: "Communication orale",           position: 3,  situation: "Présenter un projet devant un groupe." },
  { slug: "analyse_donnees",      name: "Analyse de données",            position: 4,  situation: "Tirer des conclusions d'un tableau de chiffres ou d'une série d'entretiens." },
  { slug: "gestion_projet",       name: "Gestion de projet",             position: 5,  situation: "Organiser un événement en tenant un budget et un calendrier." },
  { slug: "numerique",            name: "Compétences numériques",        position: 6,  situation: "Utiliser un tableur pour trier, calculer et présenter des informations." },
  { slug: "negociation",          name: "Négociation",                   position: 7,  situation: "Obtenir un accord avec quelqu'un qui défend un intérêt différent du vôtre." },
  { slug: "creativite",           name: "Créativité",                    position: 8,  situation: "Trouver une idée originale pour présenter un sujet." },
  { slug: "ecoute",               name: "Écoute active",                 position: 9,  situation: "Reformuler ce qu'une personne vient de dire pour vérifier que vous l'avez bien comprise." },
  { slug: "rigueur_scientifique", name: "Rigueur et méthode",            position: 10, situation: "Vérifier une information auprès de plusieurs sources avant de l'utiliser." },
  { slug: "culture_generale",     name: "Culture générale",              position: 11, situation: "Situer un événement historique ou une œuvre dans son époque." },
  { slug: "droit_politiques",     name: "Droit et politiques publiques", position: 12, situation: "Trouver le texte de loi ou le règlement qui s'applique à une situation." }
]
skills_data.each do |attrs|
  skill = Skill.find_or_create_by!(slug: attrs[:slug]) { |s| s.assign_attributes(attrs) }
  # Fill a missing situation only: a situation edited in the back office is never overwritten.
  skill.update!(situation: attrs[:situation]) if skill.situation.blank?
end
puts "✓ #{Skill.count} skills"

# ===== MOBILE OPERATORS =====
operators = [
  { name: "Orange Money",     code: "ORANGE_CI",      country_code: "CI" },
  { name: "MTN Mobile Money", code: "MTN_MOMO_CI",    country_code: "CI" },
  { name: "Wave",             code: "WAVE_CI",         country_code: "CI" },
  { name: "Moov Money",       code: "MOOV_CI",         country_code: "CI" },
  { name: "Orange Money",     code: "ORANGE_SN",       country_code: "SN" },
  { name: "Wave",             code: "WAVE_SN",          country_code: "SN" },
  { name: "Free Money",       code: "FREE_SN",          country_code: "SN" },
  { name: "Orange Money",     code: "ORANGE_CM",       country_code: "CM" },
  { name: "MTN Mobile Money", code: "MTN_MOMO_CM",     country_code: "CM" },
  { name: "MTN Mobile Money", code: "MTN_MOMO_BJ",     country_code: "BJ" },
  { name: "Moov Money",       code: "MOOV_BJ",          country_code: "BJ" },
  { name: "MTN MoMo",         code: "MTN_MOMO_GH",     country_code: "GH" },
  { name: "Vodafone Cash",    code: "VODAFONE_GH",      country_code: "GH" },
  { name: "AirtelTigo Money", code: "AIRTELTIGO_GH",    country_code: "GH" },
  { name: "Flooz",            code: "MOOV_TG",          country_code: "TG" },
  { name: "T-Money",          code: "TOGOCEL_TG",        country_code: "TG" }
]
operators.each do |op|
  MobileOperator.find_or_create_by!(code: op[:code], country_code: op[:country_code]) do |m|
    m.assign_attributes(op.merge(active: true))
  end
end
puts "✓ #{MobileOperator.count} opérateurs mobiles"

# ===== ASSESSMENT =====
assessment = Assessment.find_or_initialize_by(title: "Diagnostic Langues & Métiers")
assessment.assign_attributes(description: "Diagnostic d'orientation par academic field, profil DISC, affinités métiers et skills.", active: true)
assessment.save!

# ===== MÉTIER AFFIRMATIONS (37 métiers x 4 affirmations, clé = skill_slug) =====
# A day-to-day situation of the career, never its name. The 4th one is reverse-scored
# (reverse_affirmation_indexes: [ 3 ]): agreeing with it lowers the affinity.
METIER_AFFIRMATIONS = {
  "traducteur" => [ "Chercher le mot juste pour rendre une expression d'une langue à l'autre me plairait.", "Travailler seul(e), concentré(e) sur un texte pendant plusieurs heures me convient.", "Vérifier qu'une phrase garde le même sens une fois passée dans une autre langue m'intéresse.", "Passer mes journées à traduire des documents me lasserait vite." ],
  "comm_intl" => [ "Préparer un message adapté à des publics de plusieurs pays me plairait.", "Représenter mon organisation lors d'un salon à l'étranger m'attire.", "Animer les réseaux sociaux d'une structure présente dans plusieurs pays m'intéresse.", "Adapter sans cesse mon discours aux codes de chaque culture me fatiguerait." ],
  "resp_export" => [ "Négocier un contrat avec un client étranger me stimule.", "Suivre chaque mois les ventes réalisées sur un nouveau marché me motive.", "Voyager souvent pour rencontrer des partenaires commerciaux me convient.", "Avoir des objectifs de vente chiffrés me mettrait mal à l'aise." ],
  "localisation" => [ "Adapter une application pour qu'elle paraisse naturelle aux utilisateurs d'un autre pays m'intéresse.", "Coordonner plusieurs traducteurs qui travaillent sur un même projet me plairait.", "Vérifier qu'un même terme est employé partout dans un produit me paraît important.", "Suivre des plannings serrés avec de nombreux prestataires me découragerait." ],
  "diplomate" => [ "Défendre la position de mon pays dans une réunion internationale m'attire.", "Préparer une note sur la situation politique d'un pays voisin me plairait.", "Respecter un protocole strict lors d'une cérémonie officielle ne me dérange pas.", "Vivre plusieurs années loin de chez moi pour une mission ne m'intéresse pas." ],
  "urbaniste" => [ "Imaginer l'aménagement d'un quartier avec ses habitants me plairait.", "Lire un plan de ville pour repérer ce qui manque aux habitants m'intéresse.", "Concilier les règles d'aménagement et les souhaits des élus me paraît stimulant.", "Participer à des réunions publiques avec des habitants mécontents me pèserait." ],
  "cartographe" => [ "Transformer des données de terrain en une carte claire me plairait.", "Superposer des informations sur un logiciel de cartographie m'intéresse.", "Vérifier la précision de chaque point placé sur une carte me paraît essentiel.", "Rester de longues heures devant un écran à traiter des données me lasserait." ],
  "consultant_dev" => [ "Rencontrer les acteurs d'un village pour comprendre ses besoins me plairait.", "Rédiger un plan d'action pour relancer l'activité d'une commune m'intéresse.", "Réunir autour d'une table des élus, des associations et des entreprises me stimule.", "Me déplacer souvent sur le terrain, loin des villes, me découragerait." ],
  "charge_env" => [ "Mesurer l'empreinte écologique d'une entreprise m'intéresse.", "Convaincre une équipe d'adopter des gestes plus respectueux de l'environnement me plairait.", "Suivre des indicateurs de pollution sur plusieurs années me paraît utile.", "Rédiger des rapports réglementaires détaillés m'ennuierait." ],
  "ux_researcher" => [ "Observer une personne utiliser une application pour repérer ce qui la gêne me plairait.", "Préparer et mener des entretiens avec des utilisateurs m'intéresse.", "Transformer des dizaines de témoignages en quelques recommandations claires me stimule.", "Remettre en question le travail des designers à partir de mes observations me mettrait mal à l'aise." ],
  "statisticien" => [ "Construire un questionnaire puis analyser des milliers de réponses me plairait.", "Chercher ce que cachent les chiffres d'une enquête sur les ménages m'intéresse.", "Vérifier deux fois un calcul avant de publier un résultat me paraît normal.", "Passer mes journées sur des tableaux de chiffres m'ennuierait." ],
  "consultant_di" => [ "Animer un atelier sur les préjugés au travail me plairait.", "Aider une entreprise à recruter des profils plus variés m'intéresse.", "Aborder des sujets sensibles avec une direction ne me fait pas peur.", "Gérer des tensions entre collègues autour de l'égalité des chances m'épuiserait." ],
  "charge_ong" => [ "Coordonner un projet d'accès à l'eau dans plusieurs villages me plairait.", "Rédiger un rapport pour justifier l'usage d'un financement m'intéresse.", "Travailler avec des équipes de cultures différentes me stimule.", "Vivre dans des conditions matérielles difficiles pendant une mission me découragerait." ],
  "analyste_cult" => [ "Expliquer à une entreprise comment ses clients d'un autre pays perçoivent sa marque me plairait.", "Comparer les habitudes de consommation de plusieurs pays m'intéresse.", "Mêler entretiens et chiffres pour comprendre un comportement me stimule.", "Étudier des différences culturelles subtiles me paraîtrait trop abstrait." ],
  "ux_writer" => [ "Trouver le message d'erreur le plus clair possible pour une application me plairait.", "Écrire des textes très courts où chaque mot compte m'intéresse.", "Tester plusieurs formulations auprès d'utilisateurs pour garder la meilleure me stimule.", "Écrire des textes qui ne seront jamais signés de mon nom me frustrerait." ],
  "content_designer" => [ "Imaginer la meilleure façon de présenter une information sur un écran me plairait.", "Choisir entre un texte, une vidéo ou un schéma selon le message m'intéresse.", "Revoir un contenu après avoir vu comment les utilisateurs le lisent me stimule.", "Retravailler plusieurs fois un même contenu me lasserait." ],
  "correcteur" => [ "Repérer une faute d'accord dans un long texte me procure de la satisfaction.", "Vérifier que la ponctuation et la typographie respectent les règles me plairait.", "Relire un même document avec une grande concentration pendant des heures me convient.", "Me plonger dans les règles de grammaire m'ennuierait." ],
  "auteur" => [ "Inventer des personnages et leur histoire me plairait.", "Réécrire plusieurs fois une scène jusqu'à ce qu'elle sonne juste me stimule.", "Passer des journées seul(e) à écrire me convient.", "Vivre avec des revenus irréguliers me ferait renoncer à écrire." ],
  "resp_editorial" => [ "Choisir les sujets qui seront publiés dans un magazine me plairait.", "Encadrer une équipe de rédacteurs et relire leurs textes m'intéresse.", "Trouver un équilibre entre la qualité d'un livre et ses ventes possibles me stimule.", "Refuser le manuscrit d'un auteur me serait très difficile." ],
  "consultant_rh" => [ "Aider une entreprise à réorganiser ses équipes me plairait.", "Négocier avec des représentants du personnel ne me fait pas peur.", "Présenter des recommandations à une direction m'intéresse.", "Annoncer une décision difficile à des salariés me serait insupportable." ],
  "psycho_travail" => [ "Recevoir un salarié épuisé et l'aider à comprendre ce qu'il vit me plairait.", "Faire passer des tests pour évaluer les aptitudes d'une personne m'intéresse.", "Intervenir dans une équipe en conflit pour apaiser la situation me paraît utile.", "Écouter chaque jour des personnes en souffrance me pèserait trop." ],
  "coach" => [ "Aider une personne à trouver elle-même ses solutions me plairait.", "Poser des questions plutôt que donner des conseils me vient naturellement.", "Suivre une même personne sur plusieurs mois pour voir ses progrès me motive.", "Travailler à mon compte et chercher mes propres clients m'inquiéterait." ],
  "ing_peda" => [ "Transformer le savoir d'un expert en module de formation clair me plairait.", "Construire un parcours d'apprentissage étape par étape m'intéresse.", "Utiliser un logiciel pour créer des exercices interactifs me stimule.", "Concevoir une formation sans jamais l'animer moi-même me frustrerait." ],
  "ergonome" => [ "Observer des personnes à leur poste pour comprendre ce qui les fatigue me plairait.", "Proposer un meilleur aménagement d'un atelier ou d'un bureau m'intéresse.", "Prévenir les douleurs liées au travail me paraît important.", "Passer beaucoup de temps sur le terrain dans des usines ou des entrepôts me déplairait." ],
  "ethicien_ia" => [ "Me demander si un algorithme traite tout le monde de façon équitable m'intéresse.", "Rédiger des règles pour encadrer l'usage de l'intelligence artificielle me plairait.", "Expliquer des enjeux techniques à des personnes qui ne sont pas spécialistes me stimule.", "Discuter du fonctionnement de logiciels avec des ingénieurs m'intimiderait." ],
  "analyste_pol" => [ "Évaluer si une réforme a vraiment changé la vie des gens me plairait.", "Rédiger une note de deux pages pour un ministre m'intéresse.", "Fouiller des rapports et des données officielles me stimule.", "Travailler sur des sujets qui évoluent lentement me découragerait." ],
  "consultant_strat" => [ "Résoudre en quelques semaines un problème complexe pour une entreprise me plairait.", "Découper un problème en hypothèses à vérifier me vient naturellement.", "Changer souvent de secteur et de client me stimule.", "Travailler tard sous la pression d'une échéance me ferait fuir." ],
  "redacteur_jur" => [ "Rédiger un contrat où chaque mot a son importance me plairait.", "Expliquer une règle juridique en termes simples m'intéresse.", "Vérifier qu'un document respecte bien la réglementation me paraît important.", "Lire de longs textes de loi m'ennuierait." ],
  "archiviste" => [ "Classer des documents anciens pour qu'on les retrouve facilement me plairait.", "Numériser des fonds pour les rendre accessibles à tous m'intéresse.", "Travailler avec méthode dans un lieu calme me convient.", "Manipuler toute la journée des papiers et des registres me lasserait." ],
  "mediateur" => [ "Faire découvrir une exposition à un public qui n'a pas l'habitude des musées me plairait.", "Préparer un atelier pour des enfants autour d'une œuvre m'intéresse.", "Adapter mon discours à des visiteurs très différents me stimule.", "Parler chaque jour devant des groupes me fatiguerait." ],
  "guide" => [ "Raconter l'histoire d'un lieu à des visiteurs me plairait.", "Accueillir des groupes dans plusieurs langues m'intéresse.", "Rendre une visite vivante avec des anecdotes me vient naturellement.", "Rester debout et marcher toute la journée avec un groupe me découragerait." ],
  "data_cult" => [ "Analyser la fréquentation d'un musée ou d'un festival me plairait.", "Construire un tableau de bord pour suivre l'activité d'une institution culturelle m'intéresse.", "Chercher dans les données ce qui attire le public me stimule.", "Passer plus de temps sur des chiffres que sur les œuvres me frustrerait." ],
  "instructional" => [ "Concevoir un parcours de formation qui donne envie d'aller jusqu'au bout me plairait.", "Écrire le déroulé détaillé d'un module avant sa production m'intéresse.", "Mesurer si une formation a vraiment fait progresser les participants me paraît essentiel.", "Travailler longtemps sur un module avant de voir le résultat me découragerait." ],
  "formateur" => [ "Animer une journée de formation devant un groupe d'adultes me plairait.", "Adapter mes explications quand un participant ne comprend pas me vient naturellement.", "Préparer des supports clairs pour faire passer un message m'intéresse.", "Répéter souvent les mêmes contenus à des groupes différents me lasserait." ],
  "chef_elearning" => [ "Piloter la création d'une plateforme de cours en ligne me plairait.", "Coordonner des graphistes, des développeurs et des pédagogues m'intéresse.", "Tenir un budget et un calendrier serré me stimule.", "Gérer des imprévus techniques en fin de projet me stresserait trop." ],
  "conseiller_orient" => [ "Aider un lycéen à découvrir les métiers qui lui correspondent me plairait.", "Écouter sans juger quelqu'un qui hésite sur son avenir me vient naturellement.", "Me tenir au courant des formations et des métiers qui recrutent m'intéresse.", "Accompagner des personnes qui ne savent pas ce qu'elles veulent me découragerait." ],
  "consultant_digital" => [ "Aider une organisation à remplacer ses procédures papier par des outils numériques me plairait.", "Évaluer le niveau numérique d'une entreprise et proposer un plan m'intéresse.", "Accompagner des équipes qui ont peur du changement me stimule.", "Me former sans cesse à de nouveaux outils me fatiguerait." ]
}.freeze
REVERSE_AFFIRMATION_INDEXES = [ 3 ].freeze

# ===== 37 MÉTIERS (Career) =====
careers_data = [
  { title: "Traducteur / Interprète",                  academic_field_slug: "langues",   disc_types: %w[C S], required_skills: %w[langues_etrangeres communication_ecrite culture_generale],        skill_slug: "traducteur" },
  { title: "Chargé de communication internationale",   academic_field_slug: "langues",   disc_types: %w[I D], required_skills: %w[communication_ecrite communication_orale langues_etrangeres],     skill_slug: "comm_intl" },
  { title: "Responsable export",                       academic_field_slug: "langues",   disc_types: %w[D I], required_skills: %w[negociation langues_etrangeres gestion_projet],                    skill_slug: "resp_export" },
  { title: "Localisation Manager",                     academic_field_slug: "langues",   disc_types: %w[C S], required_skills: %w[langues_etrangeres gestion_projet numerique],                      skill_slug: "localisation" },
  { title: "Diplomate",                                academic_field_slug: "langues",   disc_types: %w[D C], required_skills: %w[langues_etrangeres negociation droit_politiques],                  skill_slug: "diplomate" },
  { title: "Urbaniste",                                academic_field_slug: "geo",       disc_types: %w[C S], required_skills: %w[analyse_donnees gestion_projet droit_politiques],                  skill_slug: "urbaniste" },
  { title: "Cartographe / Géomaticien",                academic_field_slug: "geo",       disc_types: %w[C S], required_skills: %w[analyse_donnees numerique rigueur_scientifique],                   skill_slug: "cartographe" },
  { title: "Consultant en développement local",        academic_field_slug: "geo",       disc_types: %w[D I], required_skills: %w[gestion_projet negociation analyse_donnees],                       skill_slug: "consultant_dev" },
  { title: "Chargé de mission environnement",          academic_field_slug: "geo",       disc_types: %w[S C], required_skills: %w[rigueur_scientifique communication_ecrite gestion_projet],         skill_slug: "charge_env" },
  { title: "UX Researcher",                            academic_field_slug: "socio",     disc_types: %w[C S], required_skills: %w[analyse_donnees communication_ecrite numerique],                   skill_slug: "ux_researcher" },
  { title: "Statisticien social",                      academic_field_slug: "socio",     disc_types: %w[C S], required_skills: %w[analyse_donnees rigueur_scientifique numerique],                   skill_slug: "statisticien" },
  { title: "Consultant D&I",                           academic_field_slug: "socio",     disc_types: %w[I S], required_skills: %w[communication_orale negociation culture_generale],                 skill_slug: "consultant_di" },
  { title: "Chargé de projet ONG",                     academic_field_slug: "socio",     disc_types: %w[S I], required_skills: %w[gestion_projet communication_orale langues_etrangeres],            skill_slug: "charge_ong" },
  { title: "Analyste en intelligence culturelle",      academic_field_slug: "socio",     disc_types: %w[C I], required_skills: %w[analyse_donnees langues_etrangeres culture_generale],              skill_slug: "analyste_cult" },
  { title: "UX Writer",                                academic_field_slug: "lettres",   disc_types: %w[C S], required_skills: %w[communication_ecrite numerique creativite],                        skill_slug: "ux_writer" },
  { title: "Content Designer",                         academic_field_slug: "lettres",   disc_types: %w[I C], required_skills: %w[creativite communication_ecrite numerique],                        skill_slug: "content_designer" },
  { title: "Correcteur / Réviseur éditorial",          academic_field_slug: "lettres",   disc_types: %w[C S], required_skills: %w[communication_ecrite rigueur_scientifique culture_generale],       skill_slug: "correcteur" },
  { title: "Auteur / Scénariste",                      academic_field_slug: "lettres",   disc_types: %w[I C], required_skills: %w[creativite communication_ecrite culture_generale],                 skill_slug: "auteur" },
  { title: "Responsable éditorial",                    academic_field_slug: "lettres",   disc_types: %w[D C], required_skills: %w[gestion_projet communication_ecrite creativite],                   skill_slug: "resp_editorial" },
  { title: "Consultant RH / DRH",                      academic_field_slug: "psycho",    disc_types: %w[D I], required_skills: %w[negociation communication_orale gestion_projet],                   skill_slug: "consultant_rh" },
  { title: "Psychologue du travail",                   academic_field_slug: "psycho",    disc_types: %w[S C], required_skills: %w[communication_orale rigueur_scientifique ecoute],                  skill_slug: "psycho_travail" },
  { title: "Coach professionnel",                      academic_field_slug: "psycho",    disc_types: %w[I S], required_skills: %w[communication_orale ecoute negociation],                           skill_slug: "coach" },
  { title: "Ingénieur pédagogique",                    academic_field_slug: "psycho",    disc_types: %w[C S], required_skills: %w[gestion_projet numerique communication_ecrite],                    skill_slug: "ing_peda" },
  { title: "Ergonome",                                 academic_field_slug: "psycho",    disc_types: %w[C S], required_skills: %w[analyse_donnees rigueur_scientifique numerique],                   skill_slug: "ergonome" },
  { title: "Éthicien en IA",                           academic_field_slug: "philo",     disc_types: %w[C D], required_skills: %w[rigueur_scientifique communication_ecrite numerique],              skill_slug: "ethicien_ia" },
  { title: "Analyste en politiques publiques",         academic_field_slug: "philo",     disc_types: %w[C D], required_skills: %w[analyse_donnees droit_politiques communication_ecrite],            skill_slug: "analyste_pol" },
  { title: "Consultant en stratégie",                  academic_field_slug: "philo",     disc_types: %w[D C], required_skills: %w[negociation analyse_donnees gestion_projet],                      skill_slug: "consultant_strat" },
  { title: "Rédacteur juridique",                      academic_field_slug: "philo",     disc_types: %w[C S], required_skills: %w[communication_ecrite droit_politiques rigueur_scientifique],       skill_slug: "redacteur_jur" },
  { title: "Archiviste / Documentaliste",              academic_field_slug: "histoire",  disc_types: %w[C S], required_skills: %w[rigueur_scientifique culture_generale numerique],                  skill_slug: "archiviste" },
  { title: "Médiateur culturel",                       academic_field_slug: "histoire",  disc_types: %w[I S], required_skills: %w[communication_orale culture_generale creativite],                  skill_slug: "mediateur" },
  { title: "Guide touristique",                        academic_field_slug: "histoire",  disc_types: %w[I S], required_skills: %w[communication_orale langues_etrangeres culture_generale],          skill_slug: "guide" },
  { title: "Data analyst culturel",                    academic_field_slug: "histoire",  disc_types: %w[C D], required_skills: %w[analyse_donnees numerique culture_generale],                       skill_slug: "data_cult" },
  { title: "Instructional Designer",                   academic_field_slug: "edu",       disc_types: %w[C S], required_skills: %w[gestion_projet numerique communication_ecrite],                    skill_slug: "instructional" },
  { title: "Formateur",                                academic_field_slug: "edu",       disc_types: %w[I S], required_skills: %w[communication_orale ecoute creativite],                            skill_slug: "formateur" },
  { title: "Chef de projet e-learning",                academic_field_slug: "edu",       disc_types: %w[D C], required_skills: %w[gestion_projet numerique gestion_projet],                         skill_slug: "chef_elearning" },
  { title: "Conseiller en orientation",                academic_field_slug: "edu",       disc_types: %w[S I], required_skills: %w[ecoute communication_orale culture_generale],                      skill_slug: "conseiller_orient" },
  { title: "Consultant en transformation digitale",    academic_field_slug: "edu",       disc_types: %w[D C], required_skills: %w[numerique gestion_projet negociation],                            skill_slug: "consultant_digital" }
]

Career.diagnostic.find_by(title: "Guide touristique / patrimonial")&.update!(title: "Guide touristique")

careers_data.each_with_index do |attrs, index|
  skill = Skill.find_or_initialize_by(slug: attrs[:skill_slug])
  skill.update!(name: attrs[:title], position: 13 + index)
end
puts "✓ #{Skill.count} skills (12 compétences générales + 37 compétences métier)"

seeded_career_ids = careers_data.map do |attrs|
  career = Career.find_or_initialize_by(title: attrs[:title])
  career.assign_attributes(
    status: :published,
    academic_field_slug: attrs[:academic_field_slug],
    disc_types: attrs[:disc_types],
    required_skills: attrs[:required_skills],
    affirmations: METIER_AFFIRMATIONS.fetch(attrs[:skill_slug]),
    reverse_affirmation_indexes: REVERSE_AFFIRMATION_INDEXES
  )
  career.save!
  career.trajectories.create!(axe_1: "Poste junior dans une organisation — première expérience terrain.", axe_2: "Montée en responsabilités — expert ou chef de projet.", axe_3: "Expert reconnu ou consultant indépendant — leadership sectoriel.") unless career.trajectories.exists?
  career.id
end
Career.diagnostic.where.not(id: seeded_career_ids).destroy_all
puts "✓ #{Career.diagnostic.count} métiers avec profil diagnostic"

# ===== 32 ACADEMIC FIELD QUESTIONS (Likert 1-5, 4 per academic field) =====
# A work activity, never a discipline nor a career. Questions are matched on their text:
# a new text creates a new question, and retired ones are deactivated below, never rewritten
# nor deleted, because past diagnostics' answers point to them.
interest_questions = [
  { text: "Traduire un document officiel d'une langue à une autre.",                               academic_field_slug: "langues",  position: 1  },
  { text: "Servir d'intermédiaire entre deux personnes qui ne parlent pas la même langue.",       academic_field_slug: "langues",  position: 2  },
  { text: "Adapter un site web ou une application pour des utilisateurs d'un autre pays.",        academic_field_slug: "langues",  position: 3  },
  { text: "Rédiger un courrier à un partenaire étranger dans sa propre langue.",                  academic_field_slug: "langues",  position: 4  },
  { text: "Cartographier les quartiers d'une ville.",                                             academic_field_slug: "geo",      position: 5  },
  { text: "Étudier comment les habitants se déplacent entre leur domicile et leur travail.",      academic_field_slug: "geo",      position: 6  },
  { text: "Proposer l'emplacement d'un futur marché, d'une école ou d'un centre de santé.",       academic_field_slug: "geo",      position: 7  },
  { text: "Mesurer l'effet d'une sécheresse ou d'une inondation sur une région.",                  academic_field_slug: "geo",      position: 8  },
  { text: "Mener des entretiens auprès d'habitants d'un quartier.",                               academic_field_slug: "socio",    position: 9  },
  { text: "Analyser les résultats d'une enquête menée auprès de centaines de personnes.",         academic_field_slug: "socio",    position: 10 },
  { text: "Observer comment un groupe s'organise et prend ses décisions.",                        academic_field_slug: "socio",    position: 11 },
  { text: "Chercher pourquoi certains jeunes trouvent un emploi plus facilement que d'autres.",   academic_field_slug: "socio",    position: 12 },
  { text: "Réécrire un texte pour le rendre plus clair et plus agréable à lire.",                 academic_field_slug: "lettres",  position: 13 },
  { text: "Relire un manuscrit pour en corriger les fautes et le style.",                         academic_field_slug: "lettres",  position: 14 },
  { text: "Écrire une nouvelle ou le scénario d'une courte vidéo.",                               academic_field_slug: "lettres",  position: 15 },
  { text: "Choisir les mots exacts des boutons et des messages d'une application.",               academic_field_slug: "lettres",  position: 16 },
  { text: "Écouter une personne qui traverse une difficulté au travail.",                         academic_field_slug: "psycho",   position: 17 },
  { text: "Mener un entretien d'embauche et évaluer un candidat.",                                academic_field_slug: "psycho",   position: 18 },
  { text: "Comprendre pourquoi une équipe est démotivée et proposer des solutions.",              academic_field_slug: "psycho",   position: 19 },
  { text: "Observer une personne à son poste pour rendre son travail moins pénible.",             academic_field_slug: "psycho",   position: 20 },
  { text: "Construire un argumentaire solide pour défendre une position.",                        academic_field_slug: "philo",    position: 21 },
  { text: "Analyser les conséquences d'une loi sur la vie des citoyens.",                         academic_field_slug: "philo",    position: 22 },
  { text: "Réfléchir aux règles qu'une intelligence artificielle devrait respecter.",             academic_field_slug: "philo",    position: 23 },
  { text: "Animer un débat où chacun expose des points de vue opposés.",                          academic_field_slug: "philo",    position: 24 },
  { text: "Fouiller des archives pour retrouver l'origine d'un événement.",                       academic_field_slug: "histoire", position: 25 },
  { text: "Classer et conserver des documents anciens pour qu'on puisse les consulter.",          academic_field_slug: "histoire", position: 26 },
  { text: "Faire visiter un monument en racontant son histoire.",                                 academic_field_slug: "histoire", position: 27 },
  { text: "Préparer une exposition sur le passé d'une ville ou d'une communauté.",                academic_field_slug: "histoire", position: 28 },
  { text: "Expliquer une notion difficile à un groupe d'adultes.",                                academic_field_slug: "edu",      position: 29 },
  { text: "Concevoir un cours en ligne avec des vidéos et des exercices.",                        academic_field_slug: "edu",      position: 30 },
  { text: "Aider un jeune à choisir ses études ou son futur métier.",                             academic_field_slug: "edu",      position: 31 },
  { text: "Créer un jeu ou un atelier pour faire apprendre en s'amusant.",                        academic_field_slug: "edu",      position: 32 }
]

seeded_question_ids = interest_questions.map do |q|
  DiagnosticQuestion.find_or_initialize_by(assessment: assessment, kind: "interest", text: q[:text]).tap do |dq|
    dq.academic_field_slug = q[:academic_field_slug]
    dq.position            = q[:position]
    dq.options             = []
    dq.reverse_scored      = false
    dq.active              = true
    dq.save!
  end.id
end

# ===== 32 QUESTIONS DISC (8 per type, 2 reverse-scored) =====
# A reverse-scored question describes the opposite of its type: agreeing with it lowers the type.
disc_questions = [
  { text: "Je prends facilement des décisions même sous pression.",                                        disc_type: "D", position: 33 },
  { text: "J'aime diriger des projets et déléguer les tâches.",                                             disc_type: "D", position: 34 },
  { text: "Je préfère agir vite plutôt que d'attendre la perfection.",                                      disc_type: "D", position: 35 },
  { text: "J'assume la responsabilité des résultats, bons ou mauvais.",                                     disc_type: "D", position: 36 },
  { text: "Je n'hésite pas à dire non quand une demande ne me paraît pas justifiée.",                       disc_type: "D", position: 37 },
  { text: "Un objectif ambitieux me motive plus qu'il ne m'inquiète.",                                      disc_type: "D", position: 38 },
  { text: "Je préfère qu'on me dise quoi faire plutôt que de décider moi-même.",                            disc_type: "D", position: 39, reverse_scored: true },
  { text: "J'évite de prendre position quand un désaccord éclate dans l'équipe.",                           disc_type: "D", position: 40, reverse_scored: true },
  { text: "J'adore rencontrer de nouvelles personnes et élargir mon réseau.",                               disc_type: "I", position: 41 },
  { text: "Je convaincs facilement mon entourage avec enthousiasme.",                                       disc_type: "I", position: 42 },
  { text: "En groupe, j'aime animer et créer une bonne ambiance.",                                          disc_type: "I", position: 43 },
  { text: "Je me motive par la reconnaissance et les encouragements.",                                       disc_type: "I", position: 44 },
  { text: "Prendre la parole devant un groupe me donne de l'énergie.",                                      disc_type: "I", position: 45 },
  { text: "Je partage facilement mes idées, même quand elles ne sont pas encore abouties.",                 disc_type: "I", position: 46 },
  { text: "Je préfère travailler seul(e) plutôt qu'en contact permanent avec d'autres personnes.",          disc_type: "I", position: 47, reverse_scored: true },
  { text: "Les discussions informelles entre collègues me semblent souvent une perte de temps.",            disc_type: "I", position: 48, reverse_scored: true },
  { text: "Je préfère les environnements stables et prévisibles.",                                           disc_type: "S", position: 49 },
  { text: "Je suis à l'écoute et j'aide volontiers mes collègues.",                                         disc_type: "S", position: 50 },
  { text: "Je prends le temps d'analyser avant de changer mes habitudes.",                                   disc_type: "S", position: 51 },
  { text: "Je suis loyal(e) et m'implique sur le long terme dans mes engagements.",                         disc_type: "S", position: 52 },
  { text: "Je garde mon calme quand les autres s'agitent.",                                                  disc_type: "S", position: 53 },
  { text: "Je préfère finir ce que j'ai commencé avant de passer à autre chose.",                           disc_type: "S", position: 54 },
  { text: "J'aime que mes missions changent souvent, même sans prévenir.",                                  disc_type: "S", position: 55, reverse_scored: true },
  { text: "Je m'ennuie vite quand je dois répéter les mêmes tâches.",                                       disc_type: "S", position: 56, reverse_scored: true },
  { text: "Je travaille avec méthode et j'attache de l'importance aux détails.",                            disc_type: "C", position: 57 },
  { text: "Je vérifie plusieurs fois avant de rendre un travail.",                                           disc_type: "C", position: 58 },
  { text: "Je me documente en profondeur avant de prendre position.",                                        disc_type: "C", position: 59 },
  { text: "Je préfère les règles claires et les processus bien définis.",                                    disc_type: "C", position: 60 },
  { text: "Je repère vite une erreur ou une incohérence dans un document.",                                  disc_type: "C", position: 61 },
  { text: "Avant de me lancer, je veux comprendre comment les choses fonctionnent.",                        disc_type: "C", position: 62 },
  { text: "Je préfère avancer à l'instinct plutôt que suivre une procédure.",                               disc_type: "C", position: 63, reverse_scored: true },
  { text: "Un travail à peu près juste me suffit si le délai est court.",                                   disc_type: "C", position: 64, reverse_scored: true }
]

disc_questions.each do |q|
  DiagnosticQuestion.find_or_initialize_by(assessment: assessment, kind: "disc", text: q[:text]).tap do |dq|
    dq.disc_type      = q[:disc_type]
    dq.position       = q[:position]
    dq.reverse_scored = q.fetch(:reverse_scored, false)
    dq.active         = true
    dq.save!
  end.then { |question| seeded_question_ids << question.id }
end

# ===== 12 SKILL QUESTIONS =====
skill_texts = {
  "langues_etrangeres"   => "Je parle couramment au moins une langue étrangère.",
  "communication_ecrite" => "Je rédige des textes clairs, structurés et adaptés à mon audience.",
  "communication_orale"  => "Je m'exprime avec aisance en public ou face à des interlocuteurs variés.",
  "analyse_donnees"      => "Je sais collecter, traiter et interpréter des données (qualitatives ou quantitatives).",
  "gestion_projet"       => "Je peux planifier, coordonner et suivre un projet de A à Z.",
  "numerique"            => "Je maîtrise des outils numériques avancés (tableurs, logiciels métier, code…).",
  "negociation"          => "Je suis capable de défendre une position et trouver des compromis satisfaisants.",
  "creativite"           => "J'ai une forte capacité à imaginer des solutions ou des contenus originaux.",
  "ecoute"               => "Je comprends les besoins implicites de mes interlocuteurs avec empathie.",
  "rigueur_scientifique" => "Je travaille de façon précise, vérifiable et conforme aux standards de mon domaine.",
  "culture_generale"     => "J'ai une bonne connaissance historique, littéraire, artistique et géopolitique.",
  "droit_politiques"     => "Je comprends le cadre juridique, réglementaire et institutionnel de mon secteur."
}

skill_labels = Skill.pluck(:slug, :name).to_h
skill_questions = skill_texts.each_with_index.map do |(slug, text), index|
  { label: skill_labels.fetch(slug), text: text, skill_slug: slug, position: 18 + index }
end

skill_questions.each do |q|
  DiagnosticQuestion.find_or_initialize_by(assessment: assessment, position: q[:position], kind: "skill").tap do |dq|
    dq.text            = q[:text]
    dq.skill_slug = q[:skill_slug]
    dq.options         = [ { "label" => q[:label] } ]
    dq.active          = true
    dq.save!
  end.then { |question| seeded_question_ids << question.id }
end

# ===== 148 MÉTIER SKILL QUESTIONS (37 métiers x 4 affirmations, positions 30-214) =====
careers_data.each_with_index do |attrs, career_index|
  METIER_AFFIRMATIONS.fetch(attrs[:skill_slug]).each_with_index do |affirmation_text, affirmation_index|
    position = 30 + (career_index * 5) + affirmation_index
    DiagnosticQuestion.find_or_initialize_by(assessment: assessment, position: position, kind: "skill").tap do |dq|
      dq.text       = affirmation_text
      dq.skill_slug = attrs[:skill_slug]
      dq.options    = [ { "label" => attrs[:title] } ]
      dq.active     = true
      dq.save!
    end.then { |question| seeded_question_ids << question.id }
  end
end

# Retired questions are deactivated, never deleted: past diagnostics' answers point to them
# (deleting would nullify those answers and erase what the candidate actually answered).
assessment.diagnostic_questions.active.where.not(id: seeded_question_ids).find_each { |question| question.update!(active: false) }
puts "✓ #{DiagnosticQuestion.where(assessment: assessment, kind: 'interest').active.count} academic field questions"
puts "✓ #{DiagnosticQuestion.where(assessment: assessment, kind: 'disc').active.count} questions DISC"
puts "✓ #{DiagnosticQuestion.where(assessment: assessment, kind: 'skill').active.count} skill questions"
