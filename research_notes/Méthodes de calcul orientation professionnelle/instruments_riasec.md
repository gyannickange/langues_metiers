# Scoring and occupation-matching methods of reference RIASEC career-interest instruments (O*NET Interest Profiler, Strong Interest Inventory, Self-Directed Search, congruence indices)

Notes written 2026-12-15. Primary sources were downloaded and read in full text where possible (O*NET IP Manual, O*NET Mini-IP/Short Form linkage paper, IPSF psychometric report, Strong 2004 Technical Brief, Strong 2012 Manual Supplement, PAR SDS sample Professional Report, ACT Interest Inventory Technical Manual 2023, R `holland` package source). Anything from secondary sites or my own arithmetic is flagged.

Reference point, Insertrix (summarised by the requester): 1–5 Likert interest items grouped by academic field → top 2 fields; DISC Likert → top 2 DISC types; occupation pool = occupations of the 2 fields filtered by DISC (fallback if < 2); 2 occupations kept; skills checkboxes; occupation-specific 1–5 Likert affirmations; final = 0.4 × skills% + 0.6 × affirmations%; items never show which field or occupation they measure.

---

## 1. O*NET Interest Profiler (Long Form, Short Form 60 items, Mini-IP 30 items): items, response scale, raw scores, Job Zones, occupation matching

### Takeaway
The O*NET IP sums 0–4 Likert responses into six RIASEC raw scores (0–40 on the 60-item Short Form, 0–20 on the 30-item Mini-IP). It then matches the person to occupations by the **Pearson correlation between the person's 6-score profile and each occupation's expert-rated 6-score Occupational Interest Profile (OIP)**. That is a shape-only match: the level of the scores is ignored. Results are filtered by a user-chosen Job Zone (preparation level 1–5) and labelled with fixed correlation cut-offs: r ≥ .729 "Best Fit", .608–.728 "Great Fit", 0–.607 "Good Fit". The target is 10 occupations per Job Zone.

### Cited Findings

**Forms and item counts**
- There are three forms: IP Long Form (180 items, 1999), IP Short Form (60 items, 2010), and Mini Interest Profiler (Mini-IP, 30 items, 2016, mobile, computer-scored) — [O*NET IP Manual, ch. 1–2](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- The Short Form has 10 items per RIASEC scale. The paper-and-pencil sheet lays out "60 items … organized into color-coded rows with two columns of 5 items for each RIASEC type" — [IP Manual, ch. 3](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- The Mini-IP has 5 items per RIASEC scale. Items were chosen "using item selection criteria based on Item Response Theory, RIASEC structural fidelity, content coverage, and gender balance" (Rounds, Wee, Cao, Song & Lewis, 2016) — [IP Manual, ch. 2](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- The Short Form Web version is the one delivered through My Next Move / Mi Próximo Paso and O*NET Web Services (English version for developers since June 2012, Spanish since Sept 2013) — [IP Manual, ch. 2 & 4](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- The paper-and-pencil Long Form was retired in September 2018 and replaced by the paper-and-pencil Short Form — [IP Manual, ch. 4 footnote](https://www.onetcenter.org/dl_files/IP_Manual.pdf)

**Response scale and raw score computation (exact)**
- Web Short Form and Mini-IP use a 5-point scale: "0 = 'strongly dislike,' 1 = 'dislike,' 2 = 'unsure,' 3 = 'like,' and 4 = 'strongly like.' Scores are computed by summing responses for each of the six Holland types, with a score range of 0 to 40 for the Short and 0 to 20 for the Mini." Since 2017 the anchors are emojis — [IP Manual, ch. 3 & 4](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
  - Formula: `Score_k = Σ_{i ∈ items of type k} x_i`, with x_i ∈ {0,1,2,3,4} and k ∈ {R,I,A,S,E,C}.
- Long Form (computerised and paper) used Like / Unsure / Dislike. Only "Like" counted: "summing the number of 'like' items endorsed within each category ('dislike' and 'not sure' endorsements do not contribute)". The range was 0–30 per scale — [IP Manual, ch. 3](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- The paper Short Form (2018) is dichotomous: the person checks the activities they would like to do, the score is the count of checks per type (0–10), and they report "the three interest areas with the highest scores as their interest profile" — [IP Manual, ch. 2–3](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- The move from 3 to 5 options was justified by the Strong 2005 revision rationale: "With fewer items for the Short Form, increasing the response options to five points may improve the internal consistency reliability and accuracy of measurement" — [IP Manual, ch. 4](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- Invalid-profile rule: if the client answers "strongly dislike" to all items, the profile "is likely invalid" and the client is asked to review or retake — [IP Manual, ch. 2, rule 9](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- Reliability: Short Form alphas .78–.87 (M = .81); test-retest .78–.86. Mini-IP development alphas .70–.75 (M ≈ .75) — [IP Manual, ch. 5](https://www.onetcenter.org/dl_files/IP_Manual.pdf)

**Occupation side: Occupational Interest Profiles (OIPs)**
- Each OIP "consists of six numerical scores in an invariant order (R-I-A-S-E-C) indicating how descriptive and characteristic the occupation is" for each environment. The ratings come from trained subject-matter experts, not from incumbents. Rater reliability (Goodman-Kruskal gamma) was .76 for the 2nd-generation OIPs (2008) and .86 for the 83 new occupations (2013) — [IP Manual, ch. 2](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- O*NET OnLine shows numeric profiles from 0 to 100 (e.g., Personal Financial Advisors: E = 95 … R = 0). It also shows 1-to-3-letter high-point codes, e.g., ECS — [IP Manual, ch. 1](https://www.onetcenter.org/dl_files/IP_Manual.pdf)

**Matching algorithm (exact)**
- "When linking a client's interests to OIPs, it is important that the comparisons are based on the shape or pattern of the scores, rather than the absolute level … There is no concern about directing a client to explore occupations that are 'under' or 'over' the level of interest." — [IP Manual, ch. 2](https://www.onetcenter.org/dl_files/IP_Manual.pdf); same text in [Short Form & Mini-IP Linkage Paper, 2016](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
- Index of correspondence = Pearson correlation between the client profile X (6 RIASEC scores) and the occupation profile Y (6 OIP scores). σ uses divisor N (population SD), where N = 6 scores. It "is the correspondence index most vocational counselors prefer." — [Mini-IP Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
  - Formula (the PDF's equation image did not survive text extraction; this is reconstructed from the surrounding text, which defines x̄, ȳ, σX, σY with divisor N): `r = [ (1/N) Σ_{j=1..6} (X_j − x̄)(Y_j − ȳ) ] / (σX · σY)`, with N = 6.
- Display decision rules — [IP Manual, ch. 2](https://www.onetcenter.org/dl_files/IP_Manual.pdf):
  1. Occupations are presented by Job Zone.
  2. and 3. "Very strong" match means r ≥ .729 (one-tailed p < .05). "Strong" means .608 ≤ r ≤ .728 (.05 < p < .10).
  4. There is no cap on the number of occupations per Job Zone.
  5. The goal is 10 "very strong" or "strong" occupations per Job Zone. If fewer exist, the list is filled with "the next highest available correlations that are not negative".
  6. Labels: very strong = "Best Fit", strong = "Great Fit", .000 ≤ r < .608 = "Good Fit". Lists are sorted by fit category, then alphabetically.
  7. If fewer than 7 occupations appear in a Job Zone, a message suggests trying another zone.
  8. If no occupation matches in a Job Zone, a message says so.
- Job Zones: after seeing their RIASEC profile, the client chooses a current or future Job Zone (1 = least preparation … 5 = most). The list shown is the correlation-ranked occupations within that zone, and the client can change zones with a slider — [IP Manual, ch. 3](https://www.onetcenter.org/dl_files/IP_Manual.pdf); Job Zone definition in [Mini-IP Linkage Paper](https://www.onetcenter.org/dl_files/Mini-IP_Linking.pdf)
- Fallback for flat profiles: "Find More Careers" lets the client pick a single interest area and see careers linked to it "based on their interest high-point codes", "particularly useful for clients who received few career choices … (i.e., a flat profile)" — [IP Manual, ch. 3](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- The full-profile approach is a stated design strength: "A unique strength of the IP's matching algorithm is that it utilizes the client's entire interest profile to match results to complete Occupational Interest Profiles" — [IP Manual, ch. 2](https://www.onetcenter.org/dl_files/IP_Manual.pdf)

**Item development rules relevant to Insertrix**
- Items are written as work activities ("All items were formatted as work activity statements"). They were screened for endorsement rates between 10% and 90% (later < 10% or > 75% removed), gender/ethnic endorsement differences > .30 (removed), and corrected item-total r < .30 (removed). Items were then ranked with a hexagon-conformity formula — [IP Manual, ch. 4](https://www.onetcenter.org/dl_files/IP_Manual.pdf):
  printed verbatim as "1-target scale correlation – { ( .5* opposite scale correlation) – [1.5* (alternate scale correlation 1 + alternate scale correlation 2)] – [.1 * (adjacent scale correlation 1 + adjacent scale correlation 2)]}". The leading "1-" may be a list marker or a typo, and the signs look odd. Treat the formula as approximate.
- Short Form high-point agreement: kappa = .74 with the Long Form and .59 with the Interest Finder. For comparison, Russell (2007) found kappa = .52 between Strong and SDS high-point codes — [IPSF Psychometric report](https://www.onetcenter.org/dl_files/IPSF_Psychometric.pdf)

### Inferences
- O*NET matches on 6 continuous dimensions with a correlation. Insertrix collapses to "top 2 fields" (an ordinal high-point method), which throws away the rest of the profile. O*NET keeps the full profile for matching and uses high-point codes only as a fallback for flat profiles.
- O*NET treats interest scores and preparation level (Job Zone) as separate filters: preparation is user-selected, not scored. Insertrix's DISC filter plays a similar "second filter" role, but no reference instrument uses a personality typology to filter occupations.
- With N = 6 points, Pearson r is unstable. The .729 / .608 thresholds are simply the one-tailed p < .05 / p < .10 critical values for df = 4. They are statistical conventions, not empirically validated satisfaction cut-offs.
- Correlation is undefined when a person's profile is perfectly flat (σX = 0), e.g., all "unsure". O*NET handles only the all-"strongly dislike" case explicitly.

### Gaps
- The equation image itself was not readable in the PDF text layer. The formula above is reconstructed from the surrounding definitions.
- I did not verify whether O*NET changed the OIP methodology or the IP scoring after 2019–2021 (e.g., machine-learning-generated OIPs, or a 2024+ Interest Profiler redesign). Check onetcenter.org/research.html?c=IP_CIP for post-2022 reports.
- Tie-breaking rules for equal RIASEC scores in the Web version were not found.

---

## 2. Strong Interest Inventory (2004 revision; Occupational Scales updated 2012; "Strong 244" 2023): GOT, BIS, OS, PSS, and how top occupations are selected

### Takeaway
The Strong (291 items, 5-point Like/Dislike scale since 2004) reports four layers:
- 6 General Occupational Themes (GOT, RIASEC)
- 30 Basic Interest Scales (BIS)
- 260 Occupational Scales (OS: 130 occupations × separate female/male scales, since the 2012 update)
- 5 Personal Style Scales

The occupation recommendations come only from the empirically keyed OS. Each OS keeps the items whose response percentages differ between satisfied incumbents (≥ 3 years in the job, ≥ 18 years old, no dissatisfaction) and a General Representative Sample (GRS). Scores are standardized so the occupation's own members average 50 (SD 10). The report lists the **top 10 OS for the respondent's own gender**. A score ≥ 40 means "some similarity" and ≥ 50 should "command considerable attention".

### Cited Findings

**Items and response format**
- The 2004 revision has 291 items in 6 sections (down from 317 items in 8 sections in 1994): 192 original items kept plus 99 new or modified — [Strong Technical Brief 2004 (Donnay, Thompson, Morris, Schaubhut)](https://www.psychometrics.com/wp-content/uploads/2015/08/strong_tech_brief.pdf)
- All items were converted to Likert format and expanded from 3 to 5 options: Strongly Like, Like, Indifferent, Dislike, Strongly Dislike. This "resulted in increased reliability and precision of measurement and decreased length of the inventory and its scales" — [Strong Technical Brief](https://www.psychometrics.com/wp-content/uploads/2015/08/strong_tech_brief.pdf)
- The six sections are Occupations, Subject Areas, Activities, Leisure Activities, People, and Your Characteristics — [SRA Rehabilitation Measures (secondary)](https://www.sralab.org/rehabilitation-measures/strong-interest-inventory). The "Occupations" section is 107 occupational-title items according to [Wikipedia (secondary, unverified)](https://en.wikipedia.org/wiki/Strong_Interest_Inventory)
- Normative GRS: 2,250 employed adults (1,125 women, 1,125 men), about 30% non-white, from more than 370 occupations, mean age 35 — [Strong Technical Brief](https://www.psychometrics.com/wp-content/uploads/2015/08/strong_tech_brief.pdf); N confirmed in [2012 Manual Supplement](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf)
- A shorter "Strong 244" (244 questions) was released in 2023 — [EBSCO Research Starters (secondary)](https://www.ebsco.com/research-starters/health-and-medicine/strong-interest-inventory-sii)

**Scales**
- GOT: 6 RIASEC themes, Realistic alpha = .93. Parallel 1994 vs 2004 GOT scores correlate at median r = .95 — [Strong Technical Brief](https://www.psychometrics.com/wp-content/uploads/2015/08/strong_tech_brief.pdf)
- BIS: 30 scales (up from 25), 6–12 items each (down from 5–21), median alpha .87 — [Strong Technical Brief](https://www.psychometrics.com/wp-content/uploads/2015/08/strong_tech_brief.pdf)
- PSS: 5 scales (Work Style, Learning Environment, Leadership Style, Risk Taking, Team Orientation) — [Strong Technical Brief](https://www.psychometrics.com/wp-content/uploads/2015/08/strong_tech_brief.pdf)
- OS (2004): 244 scales, "122 pairs with separate scales for women and men for each occupation". Mean length is 28 items (1994: 46). Median test-retest r = .86 — [Strong Technical Brief](https://www.psychometrics.com/wp-content/uploads/2015/08/strong_tech_brief.pdf)
- OS (2012 update, current): 260 OS (130 female + 130 male). 46 new, 30 removed, 170 unchanged. "No changes were made to the instrument itself … item content, response options … GOT, BIS, PSS … remain the same" — [Strong Manual Supplement 2012](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf)

**OS construction: empirical criterion keying**
- Who counts as an incumbent: a respondent enters an occupational criterion sample only if they (a) "could not indicate any degree of dissatisfaction with their work", (b) have at least 3 years on the job, and (c) are at least 18 years old — [Strong Manual Supplement 2012](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf)
- Method: "comparing responses of the members of each occupation with those of a general sample of employed adults to determine which items differentiate the two samples". Updated scales got "different items and scoring weights". Full details are in Strong Manual pp. 114–119 — [Strong Manual Supplement 2012](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf)
- Response percentages per item are computed for the criterion sample and the general sample, and differentiating items are kept. Raw scores of the criterion sample on its own scale set T-scores with mean 50, SD 10 — [secondary summary, Cogn-IQ](https://www.cogn-iq.org/learn/tests/strong-interest-inventory/) and [2012 Supplement](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf). The latter describes the method but not the numeric thresholds.
  - Implied formula: `OS_std = 50 + 10 × (raw − mean_raw_occ) / SD_raw_occ`, where raw = Σ (item weight × response-keyed value) over the OS's items.
- Quality gate: an OS needs Tilton's Q ≥ 1.00 (at least 1 SD separation between occupation and GRS). The median Q is 1.53, i.e., 45% overlap — [Strong Technical Brief](https://www.psychometrics.com/wp-content/uploads/2015/08/strong_tech_brief.pdf)
- GOT/BIS are norm-referenced on the GRS (standard scores). OS are referenced to the occupation's own members, so "A score of 50 on an OS is average for respondents employed in a given occupation" — [2012 Supplement](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf)

**How top occupations are selected (exact)**
- "a standard score of 40 or higher on a scale indicates that the client has some degree of similarity to people employed in the occupation and that the occupation is thus worth noting … a score of 50 or higher should command considerable attention." — [2012 Supplement](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf)
- "a top 10 list of occupations. This list shows the respondent the 10 Occupational Scales for his or her gender that have the highest scores", each linked to the O*NET description — [2012 Supplement](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf)
- Same-sex versus opposite-sex: separate scales "communicate the appropriateness of these occupations for both genders". Opposite-gender scores "were relatively similar to the corresponding same-gender scores" — [Tech Brief](https://www.psychometrics.com/wp-content/uploads/2015/08/strong_tech_brief.pdf), [2012 Supplement](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf)

### Inferences
- The Strong's occupation scoring is the conceptual opposite of a theory-driven field → occupation tree. Each occupation has its own key derived from what satisfied workers in it actually answer, and items carry no visible label. Insertrix's occupation-specific affirmations resemble an OS in spirit (occupation-specific items), but they are written a priori, not keyed against incumbents, and not normed.
- The Strong ranks all 130 occupations independently (top 10 by standard score). It never pre-filters by RIASEC theme. Insertrix's top-2-field gate means an occupation outside those fields can never surface, even if its specific affirmations would fit best.
- Satisfaction is built into the criterion definition (only non-dissatisfied, 3+ year incumbents). That is the empirical basis for claiming "people like you are satisfied in X".

### Gaps
- Exact OS item-selection thresholds (minimum percentage difference) and weight values (e.g., unit +1/−1 weights) are in the Strong Manual (Donnay et al., 2005, pp. 114–119), which is not freely available. Not verified.
- Per-section item counts other than "Occupations = 107" are unverified. The exact GOT/BIS interpretive bands (e.g., "Very High/High/Moderate/Little/Very Little" cut-offs) were not found in an accessible primary source.
- Scoring details of the 2023 "Strong 244" (whether the OS changed) were not verified.

---

## 3. Self-Directed Search (SDS, Holland; PAR, 5th ed. 2013 / Form R): sections, summary score, Summary Code, Occupations Finder, diagnostic indices, weight of interests vs competencies

### Takeaway
The SDS is self-scored. Each RIASEC summary score is the unweighted sum of "Like/Yes" counts across Activities, Competencies and Occupations, plus two 1–7 self-estimate ratings (maximum 50 per type). The 3 highest totals form the Summary Code. Occupations are found by looking up **every permutation of the 3-letter code** in the Occupations Finder (O*NET-coded, with education levels). By construction, about half of each summary score reflects interests and half reflects self-rated abilities/competencies. The PAR report also computes diagnostic signs: Iachan congruence with daydreamed occupations, consistency, differentiation, profile elevation, and commonness.

### Cited Findings
- Sections: Activities (Like/Dislike), Competencies (Yes/No), Occupations (84 occupational titles, Yes/No), Self-Estimates (12 ratings on a 1–7 scale, i.e., 2 per type) — [search summaries of PAR/NBCC sources: Dozier, Sampson & Reardon, The Professional Counselor](https://tpcjournal.nbcc.org/using-two-different-self-directed-search-sds-interpretive-materials-implications-for-career-assessment/); [PAR SDS for Veterans white paper](https://www.parinc.com/Portals/0/Webuploads/samplerpts/PAR%20WHITE%20PAPER-SDS%20for%20Veterans.pdf)
- Summary scores: "The scores from each section are transferred to a summary page and added to obtain a total score for each of the six types. The highest three total scores indicate the three-letter summary code for use with The Occupations Finder." — [iResearchNet (secondary)](https://psychology.iresearchnet.com/counseling-psychology/career-assessment/self-directed-search/)
- Example from the official PAR Professional Report (5th ed., 2016 sample):

  | Section | R | I | A | S | E | C | Code |
  |---|---|---|---|---|---|---|---|
  | Activities | 6 | 5 | 8 | 9 | 5 | 4 | SAR |
  | Competencies | 5 | 4 | 7 | 9 | 4 | 3 | SAR |
  | Occupations | 4 | 5 | 7 | 9 | 6 | 4 | SAE |
  | Self-Estimates I | 5 | 4 | 6 | 6 | 5 | 4 | ASR |
  | Self-Estimates II | 5 | 6 | 3 | 4 | 7 | 6 | EIC |
  | Summary scores | 25 | 24 | 31 | 37 | 27 | 21 | SAE |
  | Percentiles (reference group College) | 85 | 46 | 71 | 53 | 51 | 18 | |

  The summary score is the simple sum of the 5 rows (e.g., S = 9+9+9+6+4 = 37). "Profile elevation refers to the sum of the six section scores … the total number of positive responses (e.g., Yes or Like) and the two self-estimates scores" (here 165) — [PAR SDS Sample Professional Report](https://www.parinc.com/Portals/0/webuploads/samplerpts/SDS%20Sample%20Professional%20Report%20new%202016.pdf)
- "The Summary Code represents a combination of her personal interests and skills." — [PAR SDS Sample Professional Report](https://www.parinc.com/Portals/0/webuploads/samplerpts/SDS%20Sample%20Professional%20Report%20new%202016.pdf)
- Occupation lookup: "all combinations of [the] Summary Code letters were used to generate this report". The list for SAE goes through SAE, SEA, ASE, AES, ESA, EAS, each occupation with an O*NET-SOC code and an education level (ED 1–5) — [PAR SDS Sample Professional Report](https://www.parinc.com/Portals/0/webuploads/samplerpts/SDS%20Sample%20Professional%20Report%20new%202016.pdf). The same permutation rule appears for ESC → ESC, ECS, SEC, SCE, CES, CSE in [PAR Veterans white paper](https://www.parinc.com/Portals/0/Webuploads/samplerpts/PAR%20WHITE%20PAPER-SDS%20for%20Veterans.pdf)
- The size of the 5th-edition Occupations Finder differs by source: "more than 1,400" vs "over 1,200"; the 1994 edition listed 1,335 — [search summaries (secondary)](https://www.cogn-iq.org/learn/tests/self-directed-search/)
- Reliability of 5th-edition summary scales: .88–.94, standardization N = 1,739 — [Cogn-IQ (secondary)](https://www.cogn-iq.org/learn/tests/self-directed-search/)
- Diagnostic signs in the PAR report, with exact definitions — [PAR SDS Sample Professional Report](https://www.parinc.com/Portals/0/webuploads/samplerpts/SDS%20Sample%20Professional%20Report%20new%202016.pdf):
  - **Congruence**: agreement between the Aspirations Summary Code (built from the occupations the user "daydreamed about") and the SDS Summary Code. It is measured with the Iachan Index (example = 24, "High"), and High/Average/Low come from percentiles of the Iachan Index in the norm group.
  - **Coherence of aspirations**: whether the first letters of the codes of the first three aspirations agree.
  - **Consistency**: hexagon proximity of the first 2 letters (SA adjacent → high).
  - **Differentiation**: profile distinctness via the "Iachan Diff Index" (example = 4.50, "Average").
  - **Commonness**: the frequency of the code in the reference sample (example 3.0%).

### Inferences
- **Weight of interests vs competencies (my arithmetic, not a published statement).** The section maxima per type are taken from the section counts above: Activities 11 (66/6), Competencies 11 (66/6), Occupations 14 (84/6), Self-estimates 2 × 7 = 14. The maximum summary score is therefore 11 + 11 + 14 + 14 = 50. Grouping the sections:
  - Interest content (Activities + Occupations) = 25/50 = **50%**
  - Ability content (Competencies + Self-estimates) = 25/50 = **50%**
  - Self-estimates alone = 28%

  There is no explicit weighting coefficient. The weighting is implicit in item counts and scale ranges, and the 1–7 self-estimate scale gives each of those 2 items about 7× the leverage of a single Yes/No item.
- Compared with Insertrix: the SDS adds interests and self-rated competencies into one RIASEC score before matching (an interest–ability composite). Insertrix applies competencies after occupation selection (skills% for 2 pre-selected occupations) with a 40/60 skills/affirmations weighting. Both mix interests and abilities, but the SDS does it at the type level with near-equal implicit weights.
- The SDS Occupations section is fully transparent: it lists occupational titles. This is Holland's original design (VPI), which is the opposite of Insertrix's disguised items.
- Computing Iachan's (1984) differentiation as H1 − ½(H2 + H4) on the example gives 37 − ½(31 + 25) = 9. The report shows 4.50, so PAR's "Iachan Diff Index" is apparently rescaled (possibly halved). This is unresolved; see Gaps.

### Gaps
- The exact 5th-edition item counts per section (66/66/84/12 = 228) come from secondary summaries plus arithmetic, not the PAR manual itself. The 5th-edition Professional Manual (Holland & Messer, 2013) was not accessible.
- The exact formula behind PAR's "Iachan Diff Index" and the cut-offs for High/Average/Low were not found.
- No official PAR statement on the intended interest/competency weighting was found.

---

## 4. Congruence / person-environment fit metrics (Iachan, Brown & Gore C-index, profile correlation, Euclidean distance) and predictive validity

### Takeaway
Letter-code indices (Iachan M, max 28; Brown & Gore C, max 18) compare 3-letter codes and ignore score magnitudes. Profile indices (Pearson r, as used by O*NET; Euclidean distance) use all 6 scores. Meta-analyses find congruence is a better predictor of performance than raw interest scores (about .32 vs .16) and a modest predictor of job satisfaction (about r = .19). Older satisfaction meta-analyses found much weaker effects (about .10–.17).

### Cited Findings
**Iachan (1984) M index.** This is the exact implementation in the R `holland` package — [holland 0.1.2-3 source, con_iachan_holland.R](https://cran.r-project.org/src/contrib/Archive/holland/holland_0.1.2-3.tar.gz):
- Weight matrix W, indexed by (person letter position i, environment letter position j):

  | | j = 1 | j = 2 | j = 3 |
  |---|---|---|---|
  | i = 1 | 22 | 10 | 4 |
  | i = 2 | 10 | 5 | 2 |
  | i = 3 | 4 | 2 | 1 |

- `M = Σ_i Σ_j W[i,j] · 1(P_i = E_j)`. Perfect match = 22 + 5 + 1 = 28. Example: person SAE vs environment SEA → 22 (S-S) + 2 (A in pos 2 vs pos 3) + 2 (E pos 3 vs pos 2) = 26.
- The M index rewards only exact letter matches and gives no credit for hexagon-adjacent letters. The C index does give that credit — [search summary of comparative literature, holland R docs](https://search.r-project.org/CRAN/refmans/holland/html/con_brown_c_holland.html)

**Brown & Gore (1994) C index.** Exact implementation — [holland R package, con_brown_c_holland](https://search.r-project.org/CRAN/refmans/holland/html/con_brown_c_holland.html); source in [tarball](https://cran.r-project.org/src/contrib/Archive/holland/holland_0.1.2-3.tar.gz):
- `C = 3·X1 + 2·X2 + 1·X3`, where X_i compares the i-th letter of the person code with the i-th letter of the environment code on the hexagon R-I-A-S-E-C:
  - X = 3: same letter
  - X = 2: adjacent letters
  - X = 1: alternate letters (2 steps apart)
  - X = 0: opposite letters (3 steps apart)
- Range 0–18; 18 = perfect fit. Reference: Brown & Gore (1994), *J. Vocational Behavior*, 45, 310–327.

**Profile correlation.** This is O*NET's operational method: Pearson r over 6 scores, shape only, thresholds .729/.608 — [IP Manual](https://www.onetcenter.org/dl_files/IP_Manual.pdf).

**Euclidean distance.** `D = sqrt( Σ_k (P_k − E_k)² )` over the 6 RIASEC scores. It captures shape and level. Recent authors present it as the preferred, theoretically grounded measure and criticise M-index-type methods that use only 1–3 dominant dimensions for ignoring profile information — [Ertl, Hartmann & Wunderlich 2022, Frontiers in Psychology 13:816620](https://pmc.ncbi.nlm.nih.gov/articles/PMC8931396/)

**Predictive validity**
- Nye, Su, Rounds & Drasgow (2012), 60 studies, about 568 correlations: "interests are indeed related to performance and persistence in work and academic contexts … the correlations between congruence indices and performance were stronger than for interest scores alone" — [Perspectives on Psychological Science, doi:10.1177/1745691612449021](https://doi.org/10.1177/1745691612449021). Baseline-corrected r: performance .30 and persistence .36 in employed samples; .30 and .34 in academic samples, as reported by [Ertl et al. 2022](https://pmc.ncbi.nlm.nih.gov/articles/PMC8931396/)
- Nye et al. (2017) re-analysis, 92 studies: congruence predicts performance better than interest scores (baseline r = .32 vs .16) — [J. Vocational Behavior, 2017](https://www.sciencedirect.com/science/article/abs/pii/S000187911630094X) (numbers from search abstract snippet; the full text returned 403)
- Hoff, Song, Wee, Phan & Rounds (2020), 105 studies (k = 194, N = 39,602): interest fit significantly predicts overall job satisfaction, and is more strongly related to performance outcomes and to satisfaction with one's career path. Earlier meta-analyses had found non-significant results — [J. Vocational Behavior 2020, 103503](https://sciencedirect.com/science/article/abs/pii/S0001879120301287) (snippet). The pooled r = .19, 95% CI [.16, .21] is as reported by [Ertl et al. 2022](https://pmc.ncbi.nlm.nih.gov/articles/PMC8931396/)
- Older satisfaction estimates in academic contexts are much weaker: Assouline & Meir (1987) .098 (6 correlations); Tranberg et al. (1993) .095; Tsabari, Tziner & Meir (2005) only one academic study, r = −.033 — [Ertl et al. 2022](https://pmc.ncbi.nlm.nih.gov/articles/PMC8931396/). Morris (2003) dissertation meta-analysis, corrected: satisfaction .24, tenure .13, performance .29 — [PsycNET record](https://psycnet.apa.org/record/2003-95022-129)
- Ertl et al.'s own data (N = 10,226 German first-year students): satisfaction correlations were mostly < .10, and congruence showed no relation to grades — [Frontiers 2022](https://pmc.ncbi.nlm.nih.gov/articles/PMC8931396/)

### Inferences
- Insertrix's "top 2 fields" step behaves like a 2-letter high-point match with no hexagon credit and no use of magnitude. That is the class of index the literature treats as the coarsest. A profile correlation or Euclidean distance over all field scores, à la O*NET, would be the evidence-aligned upgrade.
- Realistic validity expectations for any interest-fit score: r ≈ .2–.3 with satisfaction and performance. Final percentages like "87% match" should not be presented as precise predictions.
- None of these indices combine interest fit with a personality-type filter (DISC). Insertrix's DISC gating has no counterpart in the RIASEC matching literature reviewed here.

### Gaps
- The full texts of Nye 2017 and Hoff 2020 were inaccessible (403). Moderator results by index type (whether profile correlation beats letter indices) were not extracted.
- Tinsley (2000), a critique of congruence research, and Brown & Gore's comparative evaluation results were not retrieved in full.

---

## 5. Disguised vs transparent items: do these instruments hide the occupation or field an item measures?

### Takeaway
None of the reference RIASEC instruments label items with their scale on the answer screen. However, the Strong, SDS and VPI deliberately include **transparent occupational-title items**. O*NET IP and ACT UNIACT do the opposite: they use only work-activity statements, and ACT explicitly forbids items "containing or strongly implying occupational titles". The reasons given are that title items favour people who already know occupations and carry a prestige bias. There is no published guidance favouring fully disguised items. The design choice in the field is activity statements versus job titles, not hidden versus visible scale names.

### Cited Findings
- ACT Interest Inventory (UNIACT-S, 2023 manual): 12 items per scale, Like/Indifferent/Dislike. Item guideline 6: "Items containing or strongly implying occupational titles should not be used." Rationale: "occupational titles and job duties are not used. As noted by Kuder (1977), the more help people need with career planning, the less likely they are to have knowledge about various occupations—or their knowledge may be inaccurate. Hence, interest inventories using occupational titles or job duties may not help the people who need them most. In addition, occupational titles and job duties carry a prestige subtext that clouds the measurement of interests." Other item rules: item–own-scale r > .30; male/female "like" proportion difference < .15; each response category > .05 — [ACT Interest Inventory Technical Manual, 2023](https://www.act.org/content/dam/act/unsecured/documents/ACT-Interest-Inventory-Technical-Manual.pdf)
- O*NET IP: "All items were formatted as work activity statements". Judges removed "non-work activity items (e.g., life experiences), outdated work activities, activities with a narrow focus", and items had to be "comprehensible to individuals from different backgrounds" — [IP Manual, ch. 4](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- The Vocational Preference Inventory (Holland) is "composed entirely of occupational titles" — [PAR VPI product page](https://www.parinc.com/products/VPI); Holland (1958), "A personality inventory employing occupational titles", *J. Applied Psychology*, cited in the [IP Manual references](https://www.onetcenter.org/dl_files/IP_Manual.pdf)
- The SDS Occupations section lists 84 occupational titles answered Yes/No — see section 3 sources. The Strong has an "Occupations" section (occupational titles) among its 6 sections — [SRA](https://www.sralab.org/rehabilitation-measures/strong-interest-inventory)
- Strong OS items are empirically keyed. The respondent cannot tell which of the 260 occupational scales an item feeds, since one item feeds many OS with different weights — [2012 Supplement](https://www.psychometrics.com/wp-content/uploads/2015/04/strong-manual-supplement-2012.pdf). This is inferred from the keying method, not stated as a design goal.

### Inferences
- Insertrix's policy that items never reveal the field or occupation matches the activity-statement tradition (O*NET, ACT). It is supported by the "knowledge and prestige bias" argument, but not by any finding that disguise per se improves validity.
- Insertrix's occupation-specific affirmations (phase 2, after 2 occupations are chosen) are inherently semi-transparent: a user who knows the shortlisted occupations can infer the target. That is comparable to the SDS/Strong title sections, which those publishers accept.

### Gaps
- No peer-reviewed study was found that directly compares faking or validity of disguised vs transparent RIASEC items. Searches on "faking good interest inventories" were not productive within this session's budget.
