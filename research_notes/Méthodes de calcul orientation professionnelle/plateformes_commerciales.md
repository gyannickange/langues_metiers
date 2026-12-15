# Matching and scoring methods of popular online career guidance platforms (CACG), compared to Insertrix

Scope: CareerExplorer (Sokanu), Truity, 16Personalities, MBTI Career Report (The Myers-Briggs Company), YouScience Discovery, Xello Matchmaker, Naviance (StrengthsExplorer / Do What You Are), Kuder (KCIA / Person Match), Traitify (Paradox), CliftonStrengths (Gallup), DISC-based career lists (Truity DISC, Crystal), 123test, O*NET Interest Profiler / My Next Move, CareerOneStop Skills Matcher.
Research date: December 2026. Legend: **[DOC]** = documented by publisher or technical paper; **[MKT]** = vendor marketing claim with no published evidence; **[PROP]** = proprietary/undisclosed; **[INF]** = my inference.

Insertrix reference method (for comparison): interest Likert 1–5 grouped by academic field → top 2 fields; DISC Likert → top 2 DISC types; occupation pool = occupations of the 2 fields filtered by DISC match (fallback if <2); 2 occupations kept; skills checkboxes; occupation-specific affirmations Likert 1–5; final = 0.4 × skills% + 0.6 × affirmations%; items do not reveal what they measure.

---

## Q1. Platform by platform: what is measured, item formats, and how answers are scored

### Takeaway
Only the public US tools (O*NET Interest Profiler / My Next Move, MBTI Career Report ranking rule, Kuder's historical Person Match) publish their actual matching formulas. Commercial consumer platforms (CareerExplorer, Truity, 16Personalities, YouScience, Xello, Traitify) list *what* they measure but keep the scoring and matching algorithm proprietary.

### Cited Findings

**O*NET Interest Profiler (Short Form / Mini-IP), used by My Next Move and CareerOneStop. This is the most transparent reference.**
- [DOC] Measures the 6 Holland RIASEC interests only. The long paper/computerized forms have 30 items per scale (180 items). The Short Form has 10 items per scale (60 items). The Mini-IP has 5 items per scale (30 items). — [O*NET Mini-IP Linkage Paper, 2016](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
- [DOC] Person-occupation matching uses the **Pearson correlation between the client's 6-score RIASEC profile and each occupation's RIASEC profile**. It indexes the "similarity of the shape (but not the level)". The goal is occupations with "the same high interests, as well as the same low interests". — [O*NET Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
- [DOC] Decision rules: results are shown **per Job Zone** (5 preparation levels). r ≥ .729 means "very strong" (labelled "Best Fit", one-tailed p < .05). r ≥ .608 means "strong" ("Great Fit", p < .10). 0 ≤ r < .608 means "Good Fit". The target is **10 strong/very strong occupations per Job Zone**. If fewer qualify, the list is filled with the next highest non-negative correlations. A notice appears if fewer than 7 qualify. Results are sorted by fit category, then alphabetically (no numeric %). An "all strongly dislike" profile is flagged as invalid. "Find More Careers" lists occupations by a single high-point code. — [O*NET Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
- [DOC] The response scale includes a "strongly dislike" anchor (rule 9 of the linkage paper). The full 5-point anchor set was not verified in the text I read. — [O*NET Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)

**CareerOneStop Skills Matcher (US DoL)**
- [DOC] The user rates their level on **40 skills**. A "statistical formula" compares the 40 ratings with the O*NET knowledge/skill/ability (KSA) ratings of 900+ occupations, using a subset of the 120 O*NET KSAs. The exact formula is not published on the help page. — [CareerOneStop Skills Matcher Help](https://cloudfront.careeronestop.org/Toolkit/Skills/skills-matcher-help.aspx); [BusinessWire launch 2018](https://businesswire.com/news/home/20180313005046/en/CareerOneStop%E2%80%99s-New-Skills-Matcher-Helps-Job-Seekers)

**CareerExplorer (formerly Sokanu, still marketed at sokanu.com)**
- [DOC/MKT] Measures personality, interests, work history and aspirations: fields of interest, disliked activities (e.g. standing for long periods, public speaking), education, past jobs, salary expectations, urgency of employment. The company cites "over 150 different traits". An older Sokanu page cites "over 100 traits" and a ~20-minute test. — [CareerExplorer FAQ](https://www.careerexplorer.com/faqs/careerexplorer-career-test/how-does-careerexplorer-career-test-work); [Sokanu career test](https://www.sokanu.com/career-test)
- [PROP] Responses are compared with 700+ careers (other pages say 800+) using a "proprietary algorithm". Data comes from O*NET, BLS and in-house data. Recommendations update in real time. — [CareerExplorer FAQ](https://www.careerexplorer.com/faqs/careerexplorer-career-test/how-does-careerexplorer-career-test-work)
- [MKT] Item format (Likert vs other) and any weights are not disclosed. The "machine learning on satisfied workers" description is commonly repeated, but **I found no primary page in this session that explicitly describes the ML / satisfied-worker method**. Treat it as unverified.

**Truity (Career Personality Profiler, TypeFinder, Holland Code test)**
- [DOC/MKT] The Career Personality Profiler is "based on the Holland Code and Big Five theories". It measures personality traits, strengths, values and interests and matches them "across a variety of real-world careers". A free summary is followed by a paid full report with the complete list of matching careers. — [Truity career tests page](https://truity.com/view/tests/personality-career); [Truity blog: best career tests](https://www.truity.com/blog/node/18925)
- [PROP] Item count, how the Holland and Big Five scores are combined, and the match-score scale are not published. The professional page (counselors-profiler) returned HTTP 401. — [Truity counselors page](https://www.stg-new.truity.com/page/counselors-profiler)

**16Personalities (NERIS Analytics)**
- [DOC] The 5 NERIS scales are Mind, Energy, Nature, Tactics and Identity (the Identity scale adds the -A/-T suffix). Percentages show the strength of preference for one pole based on your own answers. They are not a norm-referenced percentile, and 50% is the midpoint. The company says the model reworks Big Five traits rather than Jungian functions. — [16P: strength of individual traits](https://16personalities.com/articles/strength-of-individual-traits); [16P: MBTI vs 16Personalities](https://www.16personalities.com/articles/mbti-vs-16personalities-whats-the-difference)
- [PROP] Career output is type-based content. The paid Career Suite shows "fields, roles, and work environments" rather than a ranked, scored list. No matching algorithm is published. — [16P Pro Suite](https://www.16personalities.com/premium/pro-suite)

**MBTI Career Report (The Myers-Briggs Company, official)**
- [DOC] Occupations and job families are adapted from O*NET. The type-occupation link comes from a database of **>1.3 million working adults in 746 jobs**, all with **>2 years' tenure and self-reported job satisfaction** (e.g. 58,791 INTJs in the sample). The report covers **23 job families**, grouped as most / moderately / least attractive, plus "Most Popular" and "Least Popular" occupation lists for the type. — [MBTI Career Report sample (Loyola)](https://www.loyola.edu/_media/department/career-center/documents/mbti-career-report.pdf)
- [DOC, secondary summary] The ranking uses a **self-selection ratio**: the share of the type in the job family divided by the share of the type in the total sample. The top family is scaled to 100 and the others proportionally. (This comes from the 2020 technical brief as summarized in search results. I could not open the brief directly because the link redirected.) — [Myers-Briggs 2020 technical brief link](https://eu.themyersbriggs.com/-/media/501C1F4CBA2B4542B0DB05FA652FDF31.ashx); [MBTI Career Report product page](https://eu.themyersbriggs.com/en/shop/p/mbti-step-i/mbtisupregsup-career-report)

**YouScience Discovery (also called "Aptitude & Career Discovery", under the Brightpath product line)**
- [DOC] Aptitudes are measured through performance tasks, not self-report. There are **9 core aptitudes**: idea generation, numerical reasoning, spatial visualization, sequential reasoning, inductive reasoning, visual comparison speed, timeframe orientation, vocabulary, work approach. There are also 5 optional "brain games": numerical computation, associative memory, hand-eye coordination, visual memory, pattern memory. The full version is 11 exercises of ~4–15 min each, ~90 min total. The middle-school version measures 5 aptitudes and returns clusters. — [YouScience Discovery FAQs](https://www.youscience.com/discovery-faqs/)
- [DOC] Interests are measured with the **O*NET Interest Profiler Short Form (RIASEC)**. Aptitudes use a computerized variation of the **Ball Aptitude Battery**. — [The Science Behind YouScience (PDF)](https://resources.youscience.com/rs/806-BFU-539/images/Discovery_TheScienceBehindYouScience_Report.pdf)
- [DOC/PROP] Matching: "we compare your collection of scores (your 'profile') to the profiles of more than 600 O*NET careers… we generate 'fit' scores for you for each of those careers in terms of aptitudes, interests, and overall fit". The algorithms are "informed by decades of psychological research". The formula is not disclosed. The FAQ elsewhere says ~500 in-demand careers. — [Science Behind YouScience](https://resources.youscience.com/rs/806-BFU-539/images/Discovery_TheScienceBehindYouScience_Report.pdf); [Discovery FAQs](https://www.youscience.com/discovery-faqs/)

**Xello (Matchmaker)**
- [DOC] Phase 1 has 39 questions, answered on a scale from "Like very much" to "Dislike very much". Further phases are "Personality Style" and "Mission Complete". — [Xello Help: Students and the Matchmaker assessment](https://help.xello.world/en-us/Content/Knowledge-Base/Xello-6-12/Assessments/Students-Matchmaker.htm)
- [DOC, qualitative] Each career has **central, secondary and other "aspects"**. "The higher a student ranks an interest and the more central that aspect is to the career, the stronger the match." This is a weighted rating × centrality model. The numeric weights are not published. — [Xello Help](https://help.xello.world/en-us/Content/Knowledge-Base/Xello-6-12/Assessments/Students-Matchmaker.htm)

**Naviance (PowerSchool) self-discovery suite**
- [DOC] StrengthsExplorer (Gallup, youth version) has **78 questions, ~20 min, 10 talent themes**, and reports the **top 3** themes. It is a strengths tool, not a career matcher. "Do What You Are" is a personality survey that shows "suitable careers and majors". Its matching method is not described. — [Naviance Self Discovery Reference Guide (St Johns County)](https://www-pvhs.stjohns.k12.fl.us/college/wp-content/uploads/sites/65/2022/08/Naviance-Self-Discovery-Reference-Guide.pdf); [Broward: StrengthsExplorer task](https://www.browardschools.com//cms/lib/FL01803656/Centricity/Domain/1538/9th%20grade%20task%20-%20StrengthsExplorer.pdf)
- Note: the Naviance item counts come from school-district guides, not from PowerSchool technical documents. The Roadtrip Nation component is video and story-based exploration. I found no scoring documentation for it.

**Kuder (Kuder Career Interests Assessment, KCIA; Kuder Career Search with Person Match)**
- [DOC] The KCIA (Kuder & Zytowski, 2012) "determine[s] the relative level of interest a respondent has in each of six Holland areas" and suggests occupations. Buros has not reviewed it. — [Buros listing: KCIA](https://marketplace.unl.edu/buros/test-reviews/categories/vocations/kuder-career-search.html)
- [DOC] Kuder's historical item format is **forced-choice triads**: from each set of 3 activities, the respondent marks the one they like most and the one they like least. This format dates back to the earliest Kuder instrument. — [Kentucky OVR interest assessment doc](https://kcc.ky.gov/Vocational-Rehabilitation/seeking-services/Eligibility/Documents/interest%20-%20accessible.pdf)
- [DOC] Person Match (introduced 1980; in the Kuder Career Search): "a modification of Spearman's rank order correlation is used to compare the test taker's KCS responses with the KCS profiles of more than 2,500 individuals in the Person Match reference pool". This matches people to people (satisfied workers), not to occupation profiles. — [SAGE Encyclopedia: Kuder Career Assessments](https://sk.sagepub.com/ency/edvol/embed/careerdevelopment/chpt/kuder-career-assessments)
- [DOC] Kuder's current platform pairs the KCIA with the Kuder Skills Confidence Assessment and Super's Work Values Inventory-Revised. — [Kuder history eBook](https://kuder.com/wp-content/uploads/2023/09/0836_eBook-A-History-of-the-Kuder-Assessments_web.pdf)
- Gap: whether the current KCIA still uses triads, and how KCIA, skills confidence and values are combined (if at all).

**Traitify (acquired by Paradox; "Traitify by Paradox")**
- [DOC/MKT] An image-based assessment with a binary **"me / not me"** response to a series of captioned images. It takes ~90 seconds and covers the Big Five plus Holland occupational themes. The number of images is not stated. — [Traitify Science](https://traitify.com/science); [Greenhouse partner page "Traitify by Paradox"](https://integrations.greenhouse.com/partners/traitify)
- [PROP] The career-match computation is not described. Predictive validity is "established on a proprietary basis upon request". The main use case is hiring (matching candidates to top performers). — [Traitify Science](https://traitify.com/science); [VentureBeat](https://venturebeat.com/business/traitify-raises-12-million-to-assess-job-candidates-personalities-with-ai)

**CliftonStrengths (Gallup)**
- [DOC] Measures 34 talent themes. In StrengthsFinder 2.0, there were 177 paired-statement items with a 20-second limit per item. A 2026 technical report reportedly describes 196 paired self-descriptors. The two figures conflict, so the current item count is uncertain. — [Clifton StrengthsFinder 2.0 Technical Report](https://www.gallup.com/file/services/176321/Clifton%20StrengthsFinder%202.0%20Technical%20Report.pdf); [Gallup CliftonStrengths Technical Report page](https://www.gallup.com/cliftonstrengths/en/253790/technical-report.aspx)
- [DOC] It does not produce an occupation-matching list. The technical-report sections cover engagement, manager development, student retention and coaching. — [Gallup technical report page](https://www.gallup.com/cliftonstrengths/en/253790/technical-report.aspx)

**DISC-based career suggestions (Truity DISC, Crystal, generic sites)**
- [DOC] Truity's DISC career content assigns static occupation lists to the 12 DISC subtypes. Examples: D → entrepreneur, CEO. I → recruiter, teacher. S → nurse, pharmacist. C → engineer, data scientist. Truity cautions that DISC "can't measure passion". — [Truity: best careers for 12 DISC subtypes](https://www.truity.com/blog/best-careers-12-disc-subtypes)
- [DOC] Crystal publishes "Career Options by Personality" guides by DISC type. These are lookup tables, not a computed match. — [Crystal: Career Options by Personality (PDF)](https://docs.crystalknows.com/hubfs/Content/Career%20Options%20by%20Personality/Career%20Options%20by%20Personality.pdf)
- No DISC vendor found publishes a person-occupation matching formula. DISC-to-career links are editorial lists.

**123test (career test)**
- [Secondary] The career test is picture-based: activity photos map to RIASEC types. The third-party review I found describes "fifteen sets of pictures". 123test's own scoring and match-% computation were not found. — [CareerFoundry: 15 best career tests](https://careerfoundry.com/en/blog/career-change/career-tests/)

### Inferences
- [INF] The landscape splits into three families. (1) **Profile-similarity** models: O*NET correlation, Kuder Spearman Person Match, YouScience profile fit, CareerOneStop Skills Matcher. (2) **Weighted rating × job-attribute** models: Xello's centrality weighting. (3) **Type → lookup-list** models: 16Personalities, MBTI Career Report, DISC lists. CareerExplorer claims a fourth family (ML / proprietary) without publishing the method.
- [INF] Insertrix's interest stage (Likert summed by field → top 2) resembles a high-point-code approach (pick the top codes) more than O*NET's correlation on the full profile. O*NET deliberately uses the whole profile shape, including low interests.

### Gaps
- Exact item counts and scoring for Truity's Career Personality Profiler, the CareerExplorer test, 16Personalities (number of items and Likert points), and the current KCIA were not found in primary sources.
- I could not verify a primary CareerExplorer source for the "machine learning on satisfied workers' profiles" description.

---

## Q2. How do platforms combine interests, personality, skills and aptitudes? Are any weights published?

### Takeaway
**No commercial platform found publishes numeric weights** (nothing like 50/50 or 60/40) for combining interests, personality and skills/aptitudes. The few published formulas use a single domain: interests only (O*NET), skills only (CareerOneStop) or type only (MBTI). Multi-domain platforms combine domains through proprietary algorithms.

### Cited Findings
- [DOC] YouScience computes separate **aptitude fit, interest fit and overall fit** scores per career. How overall fit is derived from the other two is not published. — [Science Behind YouScience](https://resources.youscience.com/rs/806-BFU-539/images/Discovery_TheScienceBehindYouScience_Report.pdf)
- [DOC] The YouScience FAQ says the algorithm matches "based on fit between the student's aptitudes and the aptitudes a career requires". It also notes that aptitude and interest results often diverge (example: architecture/engineering). — [YouScience Discovery FAQs](https://www.youscience.com/discovery-faqs/)
- [DOC] Xello: interest answers are weighted by how central each aspect is to the career. Personality Style answers are part of Matchmaker, but how they affect the match is not stated. — [Xello Help](https://help.xello.world/en-us/Content/Knowledge-Base/Xello-6-12/Assessments/Students-Matchmaker.htm)
- [MKT] Truity "determines which careers are most likely to match your aptitude and satisfy your individual personality and motivational factors by combining the two systems" (Holland + Big Five). No weights are given. — [Truity blog](https://www.truity.com/blog/node/18925)
- [PROP] CareerExplorer combines interests, personality, needs, preferences, history and aspirations with a "proprietary algorithm". — [CareerExplorer FAQ](https://www.careerexplorer.com/faqs/careerexplorer-career-test/how-does-careerexplorer-career-test-work); [CareerExplorer validity page](https://careerexplorer.com/science/career-prediction-validity)
- [DOC] O*NET uses interests only. Job Zone (education/preparation level) acts as a separate filter axis rather than a weighted component. — [O*NET Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
- [DOC] Kuder offers interests, skills confidence and work values as three separate assessments. No combination formula was found. — [Kuder history eBook](https://kuder.com/wp-content/uploads/2023/09/0836_eBook-A-History-of-the-Kuder-Assessments_web.pdf)

### Inferences
- [INF] Insertrix's explicit **0.4 × skills% + 0.6 × affirmations%** is unusual in being published and fixed. I found no commercial precedent to validate those weights. Insertrix would need its own justification (expert judgment or empirical calibration).
- [INF] The most common pattern among transparent tools is to keep **domains as separate axes**: O*NET's interest fit × Job Zone, and YouScience's aptitude fit / interest fit / overall fit shown side by side. Insertrix collapses everything into one score. Showing the sub-scores separately is a documented alternative.
- [INF] Interests are the backbone of almost every platform (RIASEC on O*NET, YouScience, Truity, Kuder, Traitify, 123test). Personality is the primary driver only in type-based tools (16P, MBTI, DISC lists), and those have the weakest published career-validity evidence.

### Gaps
- No published weights for YouScience "overall fit", Truity, CareerExplorer or Xello personality.

---

## Q3. Hard filtering, global weighted ranking, or similarity/ML?

### Takeaway
Transparent tools mostly use **similarity ranking over the whole occupation database** (correlation), with hard filters used only for structural variables (Job Zone or education level). No documented platform uses a personality type as a hard gate on the occupation pool, as Insertrix does with DISC.

### Cited Findings
- [DOC] O*NET computes a similarity score (Pearson r) for every occupation. It then applies thresholds (.608 / .729) and a **per-Job-Zone partition**. Below the threshold it falls back to "next highest available correlations that are not negative" to reach 10 per zone. — [O*NET Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
- [DOC] Kuder Person Match ranks reference persons by modified Spearman rank correlation. This is nearest-neighbour matching on people. — [SAGE Encyclopedia: Kuder](https://sk.sagepub.com/ency/edvol/embed/careerdevelopment/chpt/kuder-career-assessments)
- [DOC] The MBTI Career Report ranks all 23 job families and the occupations by a type-prevalence ratio among satisfied workers. Every family is ranked and grouped (most / moderately / least attractive); none is excluded. — [MBTI Career Report sample](https://www.loyola.edu/_media/department/career-center/documents/mbti-career-report.pdf)
- [DOC] Xello rates **every** career in the database (Excellent → Poor) after phase 1. That is global ranking, not filtering. — [Xello Help](https://help.xello.world/en-us/Content/Knowledge-Base/Xello-6-12/Assessments/Students-Matchmaker.htm)
- [DOC] CareerExplorer expresses fit as a **percentile among the careers** (1–100 over 450 careers in its validity study), which implies a global ranking of all careers. — [CareerExplorer validity](https://careerexplorer.com/science/career-prediction-validity)
- [DOC] YouScience computes fit for each of 600+ careers. — [Science Behind YouScience](https://resources.youscience.com/rs/806-BFU-539/images/Discovery_TheScienceBehindYouScience_Report.pdf)

### Inferences
- [INF] Insertrix's pipeline (top-2 fields → filter by top-2 DISC → keep 2) is a **sequential hard-filter (multiple-hurdle)** design. Errors compound. A misclassified field or a DISC type near a tie removes good occupations before they are ever scored. O*NET partly addresses this risk with a fallback and a "Find More Careers" option. The closest analogue to O*NET's fallback is Insertrix's "<2 occupations" fallback.
- [INF] Given weak DISC validity (Q6), using DISC as a hard gate is the most fragile step. Lower-risk options are a soft weighting, a tie-breaker, or explanatory content only.

### Gaps
- CareerExplorer's internal pipeline (filter vs ranking vs ML) is undisclosed.

---

## Q4. Do they reveal what each item measures? Do they use forced-choice or ipsative items to reduce social desirability?

### Takeaway
Most platforms use transparent single-stimulus items (like/dislike or agree/disagree). The main faking-resistant formats are **Kuder forced-choice triads**, **Gallup's paired statements with a time limit**, and **Traitify's speeded image "me / not me"**. Only YouScience measures aptitude through performance tasks, which avoids self-report bias for that domain.

### Cited Findings
- [DOC] O*NET IP and Xello Matchmaker use like/dislike scales on work activities. Activities map transparently to interest areas, but the area label is not shown per item. — [O*NET Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf); [Xello Help](https://help.xello.world/en-us/Content/Knowledge-Base/Xello-6-12/Assessments/Students-Matchmaker.htm)
- [DOC] Xello deliberately **reveals the logic after the fact**: a "Find out why" view compares the student's answers with each career's central, secondary and other aspects, and students can change answers. — [Xello Help](https://help.xello.world/en-us/Content/Knowledge-Base/Xello-6-12/Assessments/Students-Matchmaker.htm)
- [DOC] Kuder uses forced-choice triads (most liked / least liked of three activities). — [Kentucky OVR doc](https://kcc.ky.gov/Vocational-Rehabilitation/seeking-services/Eligibility/Documents/interest%20-%20accessible.pdf)
- [DOC] Gallup uses paired self-descriptors with a 20-second response limit. The limit was chosen because development research showed a negligible non-completion rate. — [StrengthsFinder 2.0 Technical Report](https://www.gallup.com/file/services/176321/Clifton%20StrengthsFinder%202.0%20Technical%20Report.pdf)
- [DOC] Traitify uses a binary "me / not me" response to images and finishes in ~90 seconds. — [Traitify Science](https://traitify.com/science)
- [DOC] Peer-reviewed work validated a **forced-choice image-based** Big Five assessment (Hilliard et al., 2022). It is not established that this is Traitify's product. — [Journal of Intelligence 10(1):12](https://mdpi.com/2079-3200/10/1/12)
- [DOC] YouScience aptitudes are timed performance exercises. The FAQ discourages studying for them because it "can skew results". — [YouScience FAQs](https://www.youscience.com/discovery-faqs/)
- [DOC] 16Personalities percentages are explicitly intra-individual (not norm-based), so they are not comparable between people. — [16P: strength of traits](https://16personalities.com/articles/strength-of-individual-traits)

### Inferences
- [INF] Insertrix's choice to hide which field or occupation an item measures is consistent with standard practice (O*NET and Xello do not label items). However, Insertrix's occupation-specific affirmations on a 1–5 Likert are single-stimulus and fakeable. A respondent who guesses the target occupation can inflate the score. Forced-choice pairs or triads between affirmations of the 2 candidate occupations (Kuder-style) would reduce this risk, at the cost of ipsative scores.
- [INF] Insertrix's skills checkboxes resemble CareerOneStop's 40-skill self-rating. That tool uses graded levels rather than binary checkboxes.

### Gaps
- No platform publishes a social-desirability or validity scale, apart from O*NET's "all strongly dislike" invalid-profile rule.

---

## Q5. How many careers are returned, and with what kind of "match %"?

### Takeaway
Outputs range from about 10 per level (O*NET) to a full ranked database (Xello, CareerExplorer, YouScience). Most use **categorical bands** (Best/Great/Good Fit; Excellent/Good/Fair/Poor; most/moderately/least attractive) or **percentiles**, not a raw "%". Returning only 2 occupations, as Insertrix does, is far narrower than any platform reviewed.

### Cited Findings
- [DOC] O*NET / My Next Move: ~10 occupations per Job Zone × 5 zones. Labels are Best / Great / Good Fit, sorted alphabetically within each band. No percentage is shown. — [O*NET Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
- [DOC] Xello: every career gets a strength-of-match rating (Excellent, Good, Fair, Poor). — [Xello Help](https://help.xello.world/en-us/Content/Knowledge-Base/Xello-6-12/Assessments/Students-Matchmaker.htm)
- [DOC] CareerExplorer: fit is a percentile (1–100) relative to the career set (450 careers in the validity study; 700–800+ in the database). — [CareerExplorer validity](https://careerexplorer.com/science/career-prediction-validity); [CareerExplorer FAQ](https://www.careerexplorer.com/faqs/careerexplorer-career-test/how-does-careerexplorer-career-test-work)
- [DOC] MBTI Career Report: 23 job families in three attractiveness bands (bar lengths scaled so the top family = 100), plus most and least popular occupation lists. — [MBTI Career Report sample](https://www.loyola.edu/_media/department/career-center/documents/mbti-career-report.pdf)
- [DOC] YouScience: "a list of careers that fit you best" out of 600+ (or ~500) careers, with aptitude, interest and overall fit. The FAQ does not mention a numeric percentage. — [Science Behind YouScience](https://resources.youscience.com/rs/806-BFU-539/images/Discovery_TheScienceBehindYouScience_Report.pdf); [FAQs](https://www.youscience.com/discovery-faqs/)
- [DOC] Gallup / Naviance StrengthsExplorer returns the top 3 themes (top 5 in adult CliftonStrengths), not careers. — [Naviance guide](https://www-pvhs.stjohns.k12.fl.us/college/wp-content/uploads/sites/65/2022/08/Naviance-Self-Discovery-Reference-Guide.pdf)
- [Secondary] A "Match: 87%"-style percentage was seen on 123test result pages, but its computation is undocumented. — [search result summary; 123test results copy on Scribd](https://www.scribd.com/document/663644041/www-123test-com)

### Inferences
- [INF] Insertrix's 0–100% final score per occupation looks like a probability but is a weighted self-report agreement score. Following O*NET and Xello practice, bands ("very strong / strong / moderate") would avoid false precision.
- [INF] Two final occupations is a very narrow output for an exploration tool. Peers present 10+ options to encourage exploration. Insertrix could still highlight 2 while exposing a longer ranked list.

### Gaps
- Truity and 16Personalities output sizes and score formats were not documented in the sources I could access.

---

## Q6. What validity evidence is published?

### Takeaway
Strong, documented evidence exists for the **underlying instruments** (O*NET IP / RIASEC, Ball Aptitude Battery, MBTI satisfaction-based data). Platform-level matching validity is mostly self-reported (CareerExplorer, Traitify, Truity) or unavailable. **DISC has no published evidence for career matching**, and its validity is widely criticized.

### Cited Findings
- [DOC] O*NET: the Short Form and Mini-IP "generate reliable and valid profiles" (Rounds et al., 2010, 2016). The match thresholds come from correlation significance tests (p < .05 / p < .10, one-tailed, N = 6). — [O*NET Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
- [DOC/self-reported] CareerExplorer: users gave thumbs up or down to career descriptions shown in random order (including poor fits). Thumbs-up rate was **62.8% at the 100th fit percentile, 23.9% at the 90th, 13.2% at the 70th, 5.1% at the 50th, ~0% below the 20th**. The company says "roughly 90%" of variance in thumbs-up decisions is explained (statistic unspecified). The cells range from 26 to 2,798 respondents. The page acknowledges shared-method bias: the same person provides predictors and criterion. There is no independent replication. — [CareerExplorer: Validity of Career Predictions](https://careerexplorer.com/science/career-prediction-validity)
- [DOC] YouScience: the RIASEC measure is the O*NET IPSF. The aptitude battery derives from the Ball Aptitude Battery (Ball Foundation technical manual, 2002). A HumRRO review (McCloy & Putka) is cited as reporting median reliability ≈ .89, CFA-based construct validity, measurement invariance by gender and race, and convergent validity with the Employee Aptitude Survey. This is from search-result summaries of YouScience material; I did not read the HumRRO report directly. A 2016 Georgia GOSA evaluation report also exists. — [Science Behind YouScience](https://resources.youscience.com/rs/806-BFU-539/images/Discovery_TheScienceBehindYouScience_Report.pdf); [YouScience blog](https://www.youscience.com/resources/blog/the-science-behind-youscience-how-we-uncover-hidden-potential/); [GOSA 2016 YouScience evaluation](https://gosa.georgia.gov/document/publication/2016-youscience-evaluation-report-full-report/download)
- [MKT] YouScience claims that aptitudes "solidify by the age of 14" and that assessing them "eliminates bias". No outcome data is provided on the FAQ page. — [YouScience FAQs](https://www.youscience.com/discovery-faqs/)
- [DOC/self-reported] Traitify: Big Five construct validity .52–.75 and test-retest .66–.77. Sample sizes are vague ("10,000s of participants"). Predictive validity is "proprietary… upon request". — [Traitify Science](https://traitify.com/science)
- [MKT] Truity: "validated using a large global sample". No technical report was found. — [Truity tests page](https://truity.com/view/tests/personality-career)
- [DOC] MBTI Career Report: the criterion is self-selection plus satisfaction (>2 years' tenure, satisfied), N > 1.3M. This is descriptive prevalence data, not predictive validity of fit. — [MBTI Career Report sample](https://www.loyola.edu/_media/department/career-center/documents/mbti-career-report.pdf)
- [Critique] 16Personalities is not considered scientifically validated by mainstream personality psychology. This comes from a non-peer-reviewed critic. — [BiologyInsights](https://biologyinsights.com/is-16-personalities-accurate-what-the-science-says/)
- [DOC] DISC: "the DISC assessments have demonstrated no ability to predict job performance as the validity is low" despite good reliability. A 2013 German study of the DISC-based Persolog found reliability "largely" adequate but validity "not at all". — [Wikipedia: DISC assessment](https://wikipedia.com/wiki/DiSC)
- [Opinion] An industry critique says testing professionals consider DISC "unreliable and untrustworthy" for selection, and that one vendor's validity claim rested only on inter-item reliability. — [ERE: Dissecting the DISC](https://www.ere.net/dissecting-the-disc/); [Criteria Corp blog](https://www.criteriacorp.com/blog/why-you-shouldnt-use-the-disc-for-hiring)
- [DOC] Kuder KCIA has not been reviewed in the Mental Measurements Yearbook (Buros). — [Buros listing](https://marketplace.unl.edu/buros/test-reviews/categories/vocations/kuder-career-search.html)

### Inferences
- [INF] Insertrix's interest stage is built on the best-supported construct (vocational interests). Its DISC hard filter is built on the least-supported construct for career outcomes. That contrast is the main methodological risk to flag in the comparison.
- [INF] CareerExplorer's "thumbs-up rate by fit percentile" is a cheap validation design that Insertrix could copy. Show users occupations at random fit levels, collect interest ratings, and check that the rate rises with score. The design shares CareerExplorer's shared-method limitation.
- [INF] Insertrix's 0.4/0.6 weights and the occupation-specific affirmation items have no external validation. The only defensible current claim is content validity (expert-written items).

### Gaps
- I could not access independent peer-reviewed validations of CareerExplorer, Truity or 16Personalities career matching. NCDA reviews and Journal of Career Assessment articles on these specific platforms were not found in this session.
- The HumRRO report on YouScience was not read in full; its figures come from secondary summaries.
- Product status as of 2026: Traitify operates as "Traitify by Paradox". YouScience Discovery appears under a "Brightpath" product line. Sokanu is rebranded as CareerExplorer, though sokanu.com still resolves. The "Do What You Are" product inside Naviance is still listed in district guides. I did not confirm any other discontinuations.
