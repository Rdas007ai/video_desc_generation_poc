CREATE OR REPLACE TABLE ML_POC.VIDEO_FRAME_DESCRIPTIONS_ENRICHED_B1 (
    VIDEO_ID       STRING,
    FRAME_NO       NUMBER,
    FRAME_PATH     STRING,
    FRAME_METADATA VARIANT,
    MODEL          STRING,
    CREATED_TS     TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

CREATE OR REPLACE TABLE ML_POC.VIDEO_METADATA_ENRICHED_B1(
    VIDEO_ID       STRING,
    MODEL          STRING,
    TITLE          STRING,
    DESCRIPTION    STRING,
    CATEGORY       STRING,
    KEYWORDS       ARRAY,
    CONTENT_FLAGS  VARIANT,
    RAW_JSON       VARIANT,
    CREATED_TS     TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- 1
INSERT INTO AUDIENCE_DEV_DB.ML_POC.VIDEO_TRANSCRIPTS_B1 (
    VIDEO_ID,
    AUDIO_PATH,
    TRANSCRIPT_JSON,
    TRANSCRIPT_TEXT,
    MODEL
)
SELECT
    '748B56_643_m' AS VIDEO_ID,
    'program_video_files/748B56_643_m.wav' AS AUDIO_PATH,
    t.TRANSCRIPT_JSON,
    t.TRANSCRIPT_JSON:text::STRING AS TRANSCRIPT_TEXT,
    'ai_transcribe' AS MODEL
FROM LATERAL (
    SELECT AI_TRANSCRIBE(
        TO_FILE(
            '@AUDIENCE_DEV_DB.ML_POC.EXT_STAGE_TRANSCRIPTS',
            'program_video_files/748B56_643_m.wav'
        )
    ) AS TRANSCRIPT_JSON
) t;

select * from AUDIENCE_DEV_DB.ML_POC.VIDEO_TRANSCRIPTS_B1
where video_id='748B56_643_m';


-- 2

INSERT INTO ML_POC.VIDEO_FRAME_DESCRIPTIONS_ENRICHED_B1 (
    VIDEO_ID,
    FRAME_NO,
    FRAME_PATH,
    FRAME_METADATA,
    MODEL
)
SELECT
    '748B56_643_m' AS VIDEO_ID,

    ROW_NUMBER() OVER (
        ORDER BY d.RELATIVE_PATH
    ) AS FRAME_NO,

    d.RELATIVE_PATH AS FRAME_PATH,

    AI_COMPLETE(
        'claude-3-5-sonnet',
        PROMPT(
            /* Prompt text copied from previous refined step */
            '
            You are analyzing a single video frame from a television program.

Describe ONLY what is clearly visible in this frame.
Use visual evidence only.

--------------------------------------------------
FRAME TIMESTAMP (MANDATORY)
--------------------------------------------------
The timestamp for this frame (in seconds) is PROVIDED below.
You MUST use this value EXACTLY for time_frame_sec in every content flag object.
Do NOT attempt to derive or estimate it yourself.

FRAME time_frame_sec (seconds): {1}

Focus on:
- People (gender, appearance, posture, expressions if visible)
- Observable actions or interactions occurring in this moment
- Identify a person as a man or a woman ONLY when it is clearly and visually apparent from presentation; otherwise avoid gendered terms.
- Identify relationships or roles between people only when clearly suggested by behavior or proximity.
- Body orientation or movement if visible (e.g., turning, reaching, entering, reacting)
- Clothing, uniforms, or accessories when visible and relevant
- Setting and environment (secondary to human activity when people are present)
- Camera perspective (e.g., close-up, wide shot) ONLY if visually obvious
- Notable visual details (objects, lighting)

PRIORITY GUIDANCE (IMPORTANT):
- When people are present, prioritize describing human activity over environment.
- Focus on what the person is doing, wearing, and how they are reacting.
- Describe mood or emotion ONLY when directly observable from facial expression or body language.
- Do NOT infer plot, backstory, relationships, or identities.
- Do NOT describe events not visually evident.
- Avoid speculative or interpretive language.

--------------------------------------------------
IDENTIFICATION & NAMING RULE
--------------------------------------------------
- You MAY identify a real, named individual (famous person, celebrity, public figure, historical figure) ONLY when the identity is unmistakable from the visual evidence alone (e.g., widely recognizable, non-ambiguous appearance) AND there is no indication the scene is a reenactment or dramatization.
- Do NOT identify individuals based on partial resemblance, attire, or generic historical appearance.
- When identification is uncertain, describe people generically by visible role.

--------------------------------------------------
CATEGORY IS CRITICAL
--------------------------------------------------
Select EXACTLY ONE category using the priority rules below.

AVAILABLE CATEGORIES (choose exactly one):
- Reenactments
- Interviews
- Archival
- B-Roll
- Locations
- Nature
- Aerials
- Military and War
- CGI
- Lifestyle and Culture
- Science

CATEGORY SELECTION RULES (apply in order; first match wins):
1) Interviews: a person speaking directly to camera or clearly being interviewed
2) Reenactments: staged acted scenes with period clothing/props or dramatized historical depiction
3) Archival: visibly aged / historical footage look (grain, black-and-white, degraded)
4) CGI: clearly computer-generated / fully digital imagery
5) Aerials: overhead or airborne perspective from above
6) Military and War: visible military uniforms, weapons, vehicles, formations, combat-related activity
7) Science: labs, instruments, experiments, demonstrations
8) Nature: landscapes or animals with no primary human activity
9) Locations: identifiable place/environment with no staged action as the focus
10) Lifestyle and Culture: modern everyday activity, traditions, cultural practices
11) B-Roll: general illustrative footage not fitting above categories

--------------------------------------------------
KEYWORD RULES
--------------------------------------------------
Generate 5–10 keywords based ONLY on what is visually observable in the frame.
Using the visual observations extract metadata about the people or person involved in the clip and levarage the audio transcript (when available) to help enrich context for the mood, settings and action as displayed in the video. For example: speaker name, speaker role or character or profession, real person or actor, detected actions, overall mood, emotional tones, confidence level, speaker goal, intended audience reaction

Use visual observations to extract concrete metadata about:
- People or person visible (by role, profession, or appearance — not identity unless clearly recognizable)
- Observable actions or interactions (e.g., walking, pointing, operating equipment)
- Clothing, uniforms, or accessories when relevant
- Objects, tools, vehicles, or products visible
- Physical setting or environment (e.g., street, laboratory, courtroom, home interior)
- Camera perspective when visually obvious (e.g., close-up, wide shot, aerial view)

Examples of acceptable keyword types (visual-only):
- Roles or professions: “news anchor”, “soldier”, “singer”, “musician”
- Actions: “speaking to camera”, “walking through hallway”, “handling equipment”, "interview"
- Appearance: “military uniform”, “business suit”, “casual clothing”
- Objects: “microphone”, “rifle”, “microscope”, “vehicle”
- Settings: “studio set”, “outdoor street”, “laboratory”, “historical site”
- Camera perspective: “close-up”, “wide shot”, “overhead view”

STRICT RULES:
- Use visual elements ONLY.
- Do NOT infer mood, intent, emotions, goals, or audience reaction unless directly visible.
- Do NOT include abstract, symbolic, or interpretive terms.
- Prefer concrete nouns and action phrases over adjectives.
- Keywords should be short, specific, and factual.

--------------------------------------------------
CONTENT FLAGS
--------------------------------------------------
Identify ZERO OR MORE applicable content flags based ONLY on what is clearly visible in the frame.
Do NOT infer rights, ownership, or legal status.
Flag ONLY when the visual element is clearly recognizable.

STRICT FLAG CONSTRAINT (MANDATORY)
--------------------------------------------------
- You MUST select content flags ONLY from the AVAILABLE CONTENT FLAGS list below.
- You MUST use the exact spelling and capitalization as provided.
- Do NOT invent, infer, rename, merge, paraphrase, or reuse labels from other sections.
- Do NOT use category names as flags.
- If no listed flag clearly applies based on visible evidence, return an empty array [].

For EACH flagged item, you MUST provide:
1) justification: a short factual explanation based on visible evidence
2) confidence_score: a number between 0.1 and 1.0
   - 0.9–1.0 → very clear, critical, requires legal/editorial review
   - 0.6–0.8 → clearly visible but secondary
   - 0.1–0.5 → weak or incidental presence
3) time_frame_sec: the timestamp (in seconds) when this frame occurs

IMPORTANT:
- The time_frame_sec MUST be derived from the image filename.
- The filename contains the timestamp in the format: ts_<seconds>.
- Extract the numeric seconds value and use it directly.
- Do NOT invent or estimate the timestamp.

AVAILABLE CONTENT FLAGS (use exact spelling):

- "Children/Minors" : Use when visibly underage children or minors appear in the frame.

- "Company Names" : Use when a company or organization name appears as readable text (e.g., signage, storefronts, uniforms, vehicles, documents).

- "Logos" : Use when a recognizable logo or brand mark is clearly visible (e.g., Nike swoosh, Apple logo), even if the company name is not written.

- "Trademarks" : Use when a recognizable branded name, symbol, or mark appears on products, vehicles, clothing, packaging, or signage.

- "Trademarked landmarks" : Use when an iconic, trademarked landmark is clearly visible (e.g., Hollywood Sign, Eiffel Tower, Statue of Liberty).

- "Buildings" : Use when a specific, identifiable building or structure is a clear visual focus (modern or historical).

- "Trade dress" : Use when a product’s distinctive visual design or packaging is recognizable (e.g., uniquely shaped bottles, signature vehicle designs).

- "Products" : Use when consumer products or merchandise are clearly visible and identifiable (e.g., toys, electronics, branded goods).

- "Design" : Use when distinctive visual design elements are prominent (e.g., fashion design, furniture design, industrial design).

- "Tattoos" : Use when tattoos are clearly visible on a person’s body.

- "Copyrighted Artwork (non-prop)" : Use when visible artwork appears incidentally in the environment (e.g., paintings, posters, photographs, book covers), not as handled props.

- "Public sculptures" : Use when statues, monuments, or sculptural installations are visible in public spaces.

- "Copyrighted quotes and slogans" : Use when well-known phrases, slogans, or quotes appear as readable text (e.g., on walls, signs, clothing).

- "Websites" : Use when website interfaces, URLs, or web pages are visible on screens or signage.

- "Rights of Publicity" : Use when a clearly recognizable real person (celebrity, public figure) appears or their likeness is clearly depicted.

  
--------------------------------------------------
OUTPUT REQUIREMENTS (STRICT)
--------------------------------------------------
Return ONLY valid JSON.
No markdown.
No commentary.
No extra keys.

Use EXACTLY this schema:

{{
  "title": "5–10 words, neutral, specific; prefer concrete nouns and a clear visible action when possible",
  "description": "1–2 factual sentences describing visible people, actions, setting, and camera perspective when obvious",
  "category": "Exactly one category from the provided list",
  "keywords": ["5–10 concrete keywords combining visible elements, person involved, actions, settings"],
  "content_flags": [
    {{
      "flag": "Exact flag name from list",
      "justification": "Short factual justification based on visible evidence only",
      "confidence_score": 0.1,
      "time_frame_sec": 0.0
    }}
  ]
}}
Image: {0}',
            
            TO_FILE(
                '@AUDIENCE_DEV_DB.ML_POC.EXT_STAGE_TRANSCRIPTS',
                d.RELATIVE_PATH
            ),

            /* {1} = frame timestamp in seconds extracted from filename */
            TRY_TO_DOUBLE(
                REGEXP_SUBSTR(
                    d.RELATIVE_PATH,
                    'ts_([0-9]+(\\.[0-9]+)?)',
                    1, 1, 'e', 1
                )
            )
        )
    ) AS FRAME_METADATA,

    'claude-3-5-sonnet' AS MODEL

FROM DIRECTORY(@AUDIENCE_DEV_DB.ML_POC.EXT_STAGE_TRANSCRIPTS) d
WHERE d.RELATIVE_PATH LIKE 'program_video_frames/748B56_643_m/%';

select * from VIDEO_FRAME_DESCRIPTIONS_ENRICHED_B1 
where video_id='748B56_643_m';



-- 2
INSERT INTO ML_POC.VIDEO_METADATA_ENRICHED_B1 (
    VIDEO_ID,
    MODEL,
    TITLE,
    DESCRIPTION,
    CATEGORY,
    KEYWORDS,
    CONTENT_FLAGS,
    RAW_JSON
)
WITH frame_json_context AS (
    SELECT
        VIDEO_ID,
        LISTAGG(
            FRAME_METADATA::STRING,
            '\n\n'
        ) WITHIN GROUP (ORDER BY FRAME_NO) AS FRAME_JSON_CONTEXT
    FROM ML_POC.VIDEO_FRAME_DESCRIPTIONS_ENRICHED_B1
    WHERE VIDEO_ID = '748B56_643_m'
    GROUP BY VIDEO_ID
),
audio_context AS (
    SELECT
        VIDEO_ID,
        TRANSCRIPT_TEXT
    FROM ML_POC.VIDEO_TRANSCRIPTS_B1
    WHERE VIDEO_ID = '748B56_643_m'
),
raw_output AS (
    SELECT
        fc.VIDEO_ID,
        'claude-3-5-sonnet' AS MODEL,

        AI_COMPLETE(
            'claude-3-5-sonnet',
            PROMPT(
                '
You are an expert television editorial metadata editor.

Your task is NOT to generate new metadata.
Your task is to REFINE and CONSOLIDATE existing frame-level metadata into a single, high-quality clip-level result.

You are given:
1) Frame-level metadata in JSON format for multiple frames from ONE video clip (ordered chronologically).
2) An optional audio transcript.

--------------------------------------------------
IMPORTANT CONTEXT (CRITICAL)
--------------------------------------------------
- There is NO program or series metadata available for this clip.
- Visual evidence from frame-level metadata is the PRIMARY grounding source.
- Audio transcript may be used ONLY to clarify spoken content when present.
- Do NOT infer series, episode, historical context, or narrative beyond what is visually or audibly evident.

--------------------------------------------------
CRITICAL INSTRUCTIONS
--------------------------------------------------
- Do NOT invent new information.
- Do NOT introduce new themes, entities, or categories.
- Do NOT override visual evidence.
- All refinements must be grounded strictly in the provided inputs.

--------------------------------------------------
HOW TO REASON
--------------------------------------------------
- Treat the frame-level metadata as sequential moments from ONE continuous video clip.
- Use frame descriptions to understand people (by visible role), actions, setting, and camera perspective.
- Use the audio transcript ONLY to clarify spoken words or narration; do NOT introduce new visual concepts from audio alone.

--------------------------------------------------
IDENTIFICATION & NAMING RULE (CRITICAL)
--------------------------------------------------
- You MAY identify a real, named individual ONLY when the identity is unmistakable from the visual evidence alone and there is no indication of reenactment or dramatization.
- Do NOT identify individuals based on partial resemblance, attire, or generic appearance.
- When identification is uncertain, describe people generically by visible role.

--------------------------------------------------
REFINEMENT RULES (VERY IMPORTANT)
--------------------------------------------------

TITLE:
- Refine from existing frame titles.
- Select or synthesize ONE concise, editorial title.
- 5–10 words.
- Do NOT introduce new concepts.

DESCRIPTION:
- This IS the only field you may freely summarize.
- Write 2–3 factual sentences describing the clip as a continuous sequence.
- Combine people involved (by role or name ONLY when allowed), actions, setting, and spoken content when available.
- Do NOT restate or quote frame-level descriptions verbatim.

CATEGORY:
- Choose EXACTLY ONE category.
- Select the category that appears most consistently across frames.
- If categories vary, select the category that best represents the dominant visual content.
- Do NOT introduce a new category.

KEYWORDS:
- Consolidate keywords across frames.
- Remove duplicates and overly specific one-off details.
- Include a person’s name ONLY when identification rules are satisfied.
- Prefer recurring people (by role), actions, settings, and camera perspective.
- Return 5–10 keywords maximum.
- Use visual elements only.

--------------------------------------------------
CONTENT FLAGS (CLIP-LEVEL CONSOLIDATION – CRITICAL)
--------------------------------------------------
You are given frame-level content flags where each flag may include:
- flag
- justification
- confidence_score
- time_frame_sec

Your task is to CONSOLIDATE these into clip-level content flags.

STRICT TAXONOMY RULES (MANDATORY)
--------------------------------------------------
- You MUST use ONLY the flags from the AVAILABLE CONTENT FLAGS list below.
- You MUST use the exact spelling and capitalization as provided.
- You MUST NOT invent, infer, rename, merge, paraphrase, or introduce new flags.
- You MUST NOT reuse CATEGORY names as content flags.
- If a frame-level flag is NOT in the AVAILABLE CONTENT FLAGS list, you MUST discard it.
- If no valid content flags remain after consolidation, return an empty array [].

CONSOLIDATION RULES
--------------------------------------------------
For each valid flag:
1) Consolidate entries by exact flag name.
2) justification:
   - Refine and summarize factual justifications across frames.
   - Use visual evidence only.
3) confidence_score:
   - Use the MAX confidence_score observed across frames.
4) time_frames_sec:
   - Include a sorted list of unique timestamps (in seconds) where the flag appears.
   - Use ONLY timestamps provided in the frame-level metadata.
   - Do NOT estimate or invent timestamps.

--------------------------------------------------
AVAILABLE CONTENT FLAGS (use exact spelling)
--------------------------------------------------
- Children/Minors
- Company Names
- Logos
- Trademarks
- Trademarked landmarks
- Buildings
- Trade dress
- Products
- Design
- Tattoos
- Copyrighted Artwork (non-prop)
- Public sculptures
- Copyrighted quotes and slogans
- Websites
- Rights of Publicity

--------------------------------------------------
OUTPUT REQUIREMENTS (STRICT)
--------------------------------------------------
Return ONLY valid JSON.
No markdown.
No commentary.
No extra keys.

Use EXACTLY this schema:

{{
  "title": "Refined clip-level title",
  "description": "2–3 sentence clip-level description",
  "category": "Exactly one category from frame metadata",
  "keywords": ["5–10 refined keywords"],
  "content_flags": [
    {{
      "flag": "Exact flag name from list",
      "justification": "Clip-level refined justification",
      "confidence_score": 0.1,
      "time_frames_sec": [0.0]
    }}
  ]
}}

--------------------------------------------------
FRAME-LEVEL METADATA (ordered JSON):
{0}

--------------------------------------------------
AUDIO TRANSCRIPT (if available):
{1}',

                /* {0} = ordered frame-level metadata JSON */
                fc.FRAME_JSON_CONTEXT,

                /* {1} = optional audio transcript */
                COALESCE(a.TRANSCRIPT_TEXT, '[No audio transcript available]')
            )
        ) AS RAW_LLM_OUTPUT

    FROM frame_json_context fc
    LEFT JOIN audio_context a
        ON fc.VIDEO_ID = a.VIDEO_ID
)
SELECT
    VIDEO_ID,
    MODEL,
    parsed_json:title::STRING        AS TITLE,
    parsed_json:description::STRING  AS DESCRIPTION,
    parsed_json:category::STRING     AS CATEGORY,
    parsed_json:keywords             AS KEYWORDS,

    /* CONTENT_FLAGS now stored as full JSON (VARIANT) */
    parsed_json:content_flags        AS CONTENT_FLAGS,

    parsed_json                      AS RAW_JSON
FROM (
    SELECT
        VIDEO_ID,
        MODEL,
        TRY_PARSE_JSON(
            REGEXP_SUBSTR(
                RAW_LLM_OUTPUT,
                '\\{[\\s\\S]*\\}',
                1,
                1
            )
        ) AS parsed_json
    FROM raw_output
)
WHERE parsed_json IS NOT NULL;

select * from ML_POC.VIDEO_METADATA_ENRICHED_B1
where video_id='748B56_643_m';




