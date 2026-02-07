# BrainBolt - Design Decisions & Research

This document explains the reasoning behind BrainBolt's scoring, leaderboard, streak, adaptive difficulty, and anti-abuse systems. Each decision is backed by market research and industry patterns.

---

## Table of Contents
1. [Scoring System](#1-scoring-system)
2. [Adaptive Difficulty Algorithm](#2-adaptive-difficulty-algorithm)
3. [Streak System & Decay](#3-streak-system--decay)
4. [Leaderboard Design](#4-leaderboard-design)
5. [Anti-Spam & Abuse Prevention](#5-anti-spam--abuse-prevention)
6. [Database Choice (PostgreSQL)](#6-database-choice-postgresql)
7. [Session Bounds](#7-session-bounds)
8. [Question Non-Repetition](#8-question-non-repetition)
9. [Edge Cases](#9-edge-cases)

---

## 1. Scoring System

### Our Formula
```
Base Score   = difficulty_level × 10       (range: 10-50 points)
Streak Mult  = 1.0 + (0.1 × min(streak, 10))  (range: 1.0x - 2.0x)
Final Score  = Base Score × Streak Multiplier   (only on correct answers; 0 on wrong)
```

### Score Table
| Difficulty | Base | Streak 0 (1.0x) | Streak 3 (1.3x) | Streak 5 (1.5x) | Streak 10+ (2.0x) |
|-----------|------|-----------------|-----------------|-----------------|-------------------|
| 1 (Trivial) | 10 | 10 | 13 | 15 | 20 |
| 2 (Easy)    | 20 | 20 | 26 | 30 | 40 |
| 3 (Medium)  | 30 | 30 | 39 | 45 | 60 |
| 4 (Hard)    | 40 | 40 | 52 | 60 | 80 |
| 5 (Expert)  | 50 | 50 | 65 | 75 | 100 |

### Why This Formula? (Market Research)

**Kahoot! approach** (our primary reference):
- Formula: `(1 - (response_time / question_timer) / 2) × max_points`
- Max 1000 pts per question; speed is the primary differentiator
- Streak bonus: +100 (2 correct), +200 (3 correct), +500 (5+ correct, capped)
- Source: [Kahoot Help Center - How Points Work](https://support.kahoot.com/hc/en-us/articles/115002303908-How-points-work)

**Trivia Crack approach**:
- Flat 10 points per correct answer regardless of difficulty
- Separate percentage-based category scores (0-100)
- Source: [Corona Insights - Measuring Trivia Crack Scores](https://www.coronainsights.com/2015/05/measuring-trivia-crack-scores-the-fourth-in-a-series-of-posts-analyzing-trivia-crack/)

**Our decision**: We chose **difficulty-weighted scoring** over Kahoot's speed-based or Trivia Crack's flat model because:
1. **Speed-based scoring penalizes careful thinkers** — in an adaptive quiz, the goal is to measure knowledge depth, not reaction time
2. **Flat scoring (Trivia Crack) doesn't reward progression** — answering a trivial question shouldn't equal answering an expert question
3. **Difficulty × 10 creates a clear 5x reward gradient** — expert questions are worth 5x trivial ones, making it mathematically impossible to out-score skilled players by spamming easy questions
4. **Streak multiplier adds engagement** without dominating the score (max 2x, so difficulty still matters more than streak)

### Fairness Analysis
A spammer answering only level-1 questions at max streak: `10 × 2.0 = 20 pts/question`
A skilled player answering level-5 at max streak: `50 × 2.0 = 100 pts/question`

Even at max streak, the skilled player earns **5x more per question**. Combined with rate limiting (30 answers/min), a spammer would need 5x the time to match a skilled player's score. This makes the system resistant to gaming.

---

## 2. Adaptive Difficulty Algorithm

### Our Approach: Bandwidth System (Step Ladder)
```
5 levels: 1 (Trivial) → 2 (Easy) → 3 (Medium) → 4 (Hard) → 5 (Expert)
Starting level: 2 (Easy)
Correct answer → difficulty += 1 (capped at 5)
Wrong answer   → difficulty -= 1 (floored at 1)
```

### Alternatives Considered

**1. Computerized Adaptive Testing (CAT)**
- Used by: GMAT, GRE, NCLEX
- How it works: Uses Item Response Theory (IRT) to estimate ability after each response, selects next question where student has ~50% success probability
- Pros: Highly accurate ability estimation, fewer questions needed
- Cons: Requires pre-calibrated question bank with IRT parameters (expensive upfront investment), complex implementation
- Sources:
  - [Wikipedia - Computerized Adaptive Testing](https://en.wikipedia.org/wiki/Computerized_adaptive_testing)
  - [Assess.com - CAT Complete Guide](https://assess.com/computerized-adaptive-testing/)
  - [GMAT Adaptive Algorithm](https://analystprep.com/blog/what-you-need-to-know-about-the-gmat-adaptive-testing-algorithm/)

**2. Elo Rating System**
- Used by: Chess, educational platforms for math/geography/language learning
- How it works: Treats each answer as a "match" between student (rating) and question (difficulty rating). Both ratings update after each answer.
- Pros: Self-calibrating question difficulty, handles varying user skill well
- Cons: Requires initial calibration period, cold-start problem for new questions
- Sources:
  - [Elo Rating in Online Learning - e-mentor.edu.pl](http://www.e-mentor.edu.pl/artykul/index/numer/82/id/1444)
  - [Elo in Adaptive Education - ScienceDirect](https://www.sciencedirect.com/science/article/abs/pii/S036013151630080X)

**3. Glicko-2 Rating System**
- Improvement over Elo with Rating Deviation (RD) for confidence intervals
- Faster adaptation when player is improving or declining rapidly
- Source: [Glicko Rating System - Wikipedia](https://en.wikipedia.org/wiki/Glicko_rating_system)

### Why We Chose the Bandwidth System

1. **No question calibration needed** — our questions are seeded with static difficulty levels (1-5), not statistically calibrated. CAT/Elo require calibrated item parameters.
2. **Transparent to users** — "you got it right, difficulty goes up" is easy to understand and motivating. Elo adjustments are opaque.
3. **Ping-pong at boundary is desirable** — when a user oscillates between levels 3 and 4, it means the system has found their skill boundary. They get challenged ~50% of the time, which is the optimal engagement zone (same target as CAT, achieved simpler).
4. **Upgrade path is clear** — we can migrate to Elo-based matching after accumulating enough answer data to calibrate question difficulty statistically.

### Starting at Level 2 (Not 3)
We start at Easy (2) instead of Medium (3) because:
- First impression matters — a user who gets their first question wrong is more likely to disengage
- Easy questions build confidence; the system ramps up to their level within 2-3 correct answers
- Source: CAT best practice — "Start with a medium-easy item" ([Caveon - What is CAT?](https://caveon.com/resource/what-is-computerized-adaptive-testing-cat/))

---

## 3. Streak System & Decay

### Streak Mechanics
```
Correct answer → streak += 1
Wrong answer   → streak = 0 (full reset)
Multiplier     → 1.0 + (0.1 × min(streak, 10))  → capped at 2.0x
Max streak     → tracked separately, never resets (used for leaderboard)
```

### Day-Based Decay
```
When user returns after N calendar days of inactivity:
  streak = max(streak - N, 0)

Same calendar day = no decay (play once daily to maintain streak)
```
Example: streak=8, last played 3 days ago → streak=5 on return.

### Market Research on Streak Systems

**Kahoot! Answer Streaks**:
- Additive bonus: 2-in-a-row = +100, 3-in-a-row = +200, 5+ = +500 (flat cap)
- Source: [Inside Kahoot - Experimenting with Answer Streaks](https://medium.com/inside-kahoot/experimenting-with-answer-streaks-to-help-make-learning-awesome-3b3357e42595)

**Overwatch Win Streaks**:
- Originally aggressive multipliers; later adjusted to be "less aggressive" to avoid rapid rank swings
- Lesson: too-high streak multipliers create volatile leaderboards
- Source: [Dot Esports - Win/Loss Streak Multiplier Adjusted](https://dotesports.com/overwatch/news/win-loss-streak-overwatch-multiplier-14084)

**Match-3 Games (Candy Crush, etc.)**:
- Reset to 0 after any loss
- Ladder progression with increasing rewards
- Cap after 5-10 consecutive wins
- Source: [Medium - Design of Streak Systems in Match-3 Games](https://medium.com/@abhayram/the-design-of-streak-systems-in-match-3-games-e9c6787a1a9e)

**Mobile Game Win Streaks** (general pattern):
- Most effective as "gift that keeps on giving" — escalating rewards that create emotional investment
- Source: [Deconstructor of Fun - Win Streak](https://www.deconstructoroffun.com/blog/2024/8/5/win-streak-the-gift-that-keeps-on-giving)

### Why Our Design

1. **Cap at 2.0x (10 streak)**: We chose a moderate cap based on Overwatch's lesson — aggressive multipliers destabilize leaderboards. Our 2.0x max means streak doubles your score at best, but difficulty still matters more (5x gradient).

2. **Full reset on wrong answer**: Industry standard across Kahoot, match-3 games, and competitive games. Partial-reset alternatives (e.g., streak -= 3) reduce the stakes and make streaks less meaningful.

3. **Day-based decay (not minute-based)**:
   - Minute-based decay punishes bathroom breaks and phone calls
   - Day-based decay rewards daily engagement (like Duolingo streaks)
   - A user shouldn't lose streak progress because they took a 10-minute break mid-session
   - 1 point per day is gentle enough to maintain engagement without being punitive

4. **Max streak never decays**: The streak leaderboard tracks your best-ever run, which is a permanent achievement. Current streak is the volatile, engagement-driving metric.

---

## 4. Leaderboard Design

### Two Leaderboards
1. **Total Score** — lifetime aggregate across all sessions (rewards long-term engagement)
2. **Max Streak** — best-ever consecutive correct answers (rewards peak performance)

### Architecture: Denormalized Leaderboard Tables
```
leaderboard_scores  (user_id UNIQUE, total_score DESC INDEX)
leaderboard_streaks (user_id UNIQUE, max_streak DESC INDEX)
```

Updated transactionally with each answer submission. Top-N queries use the descending index for O(log N) lookups.

### Why Denormalized Tables Instead of Querying Sessions

**Alternative 1**: `SELECT user_id, SUM(session_score) FROM quiz_sessions GROUP BY user_id ORDER BY 1 DESC`
- Scans all sessions, gets slower as data grows
- Full table scan on every leaderboard view

**Alternative 2**: Materialized view refreshed periodically
- Stale data between refreshes (doc requires "immediate update after each answer")
- Refresh is expensive

**Our choice**: Denormalized tables updated in the same transaction as the answer.
- O(1) write (UPDATE single row)
- O(log N) read (index scan for top-10)
- Always consistent (same transaction)
- Trade-off: slight write overhead per answer, but reads are far more frequent than writes

### Scaling Strategy (Future)
At scale (>100K users), the `COUNT(*) WHERE total_score > X` rank query becomes expensive. Solutions:
- **Redis Sorted Sets**: `ZADD leaderboard:score user_id score`, `ZRANK` gives O(log N) rank
- **PostgreSQL dense_rank()**: Pre-compute ranks in a background job
- For MVP scale (<1000 users), the current approach handles sub-millisecond queries.

### Why Lifetime Aggregate (Not Best Session)

**Alternative**: Rank by best single-session score
- Pros: Rewards peak performance, simpler
- Cons: A user who plays 100 sessions averaging 500 pts ranks below a user with one lucky 600-pt session

**Our choice**: Lifetime aggregate rewards sustained engagement. A user who plays regularly and improves over time climbs the leaderboard naturally, which aligns with the "infinite quiz" concept.

---

## 5. Anti-Spam & Abuse Prevention

### Our Stack
1. **Rate Limiting** — 30 answers/minute (Rails built-in `rate_limit`)
2. **Minimum Response Time** — correct answers < 2s flagged; hard questions < 3s flagged
3. **Server-Side Scoring** — client never computes or sends scores
4. **Idempotent Submissions** — UUID + unique DB constraint prevents double-scoring
5. **Question Mismatch Check** — can only answer the question actually served to you
6. **Optimistic Locking** — `state_version` prevents concurrent session corruption

### Market Research

**Server-Side Validation** (fundamental):
- Client-side score calculation is vulnerable to tampering
- All scoring logic must run server-side
- Source: [Medium - How Game Devs Detect and Stop Cheating](https://medium.com/@amol346bhalerao/how-game-developers-detect-and-stop-cheating-in-real-time-0aa4f1f52e0c)

**Behavioral Baselines & Anomaly Detection**:
- Track average response times, accuracy per difficulty band
- Flag statistical outliers (3-sigma from baseline)
- Source: [Genieee - How to Prevent Cheating in Multiplayer Games](https://genieee.com/how-to-prevent-cheating-in-multiplayer-games/)

**Bot Detection Patterns**:
- Response timing analysis (bots have unnaturally consistent timing)
- Browser/device fingerprinting
- CAPTCHA challenges for suspicious accounts
- Sources:
  - [DataDome - Bot Detection Tools](https://datadome.co/guides/bot-protection/tools/)
  - [HUMAN Security - Bot Detection](https://www.humansecurity.com/platform/solutions/bot-detection-mitigation/)
  - [Cloudflare - Per-Customer Bot Defenses](https://blog.cloudflare.com/per-customer-bot-defenses/)

### Why We Flag Instead of Block

Our `flagged` column on `answer_logs` records suspicious answers but still processes them normally. This is intentional:
- **Stealth flagging** doesn't tip off the abuser (they don't know they're caught)
- Allows post-hoc review before taking action
- Avoids false positives blocking legitimate fast users
- Industry standard: flag → review → action, not automatic blocking

### Idempotency Design
```
Client generates UUID v4 → sends as idempotency_key with answer
DB has UNIQUE index on idempotency_key
Duplicate → returns cached result from first submission
```
This handles: double-clicks, network retries, malicious replay attacks. The unique constraint is enforced at the database level, making it race-condition-proof.

---

## 6. Database Choice (PostgreSQL)

### Why PostgreSQL Over Alternatives

| Requirement | PostgreSQL | MongoDB | DynamoDB |
|---|---|---|---|
| ACID transactions across score + streak + leaderboard | Native, single `BEGIN/COMMIT` | Multi-doc transactions (4.0+) with perf penalty | Limited to 25 items per transaction |
| Leaderboard top-N query | `ORDER BY DESC LIMIT 10` — index scan | Requires aggregation pipeline | No cross-partition `ORDER BY` |
| Rank computation | `COUNT(*) WHERE score > X` — indexed | `$match + $count` pipeline | Must maintain separate rank structure |
| JSONB for choices/tags | Native JSONB with indexing | Native (this is where document DBs shine) | Native |
| Unique constraint (idempotency) | DB-level enforcement, race-safe | Unique index exists but weaker in sharded clusters | Conditional writes work but complex |
| Operational simplicity | Single system | Single system | AWS dependency |

### Why Not Redis (for MVP)
The doc mentions Redis for caching (section on Caching Expectations). For MVP:
- PostgreSQL handles all read patterns in sub-5ms with proper indexes
- Adding Redis means: separate service, cache invalidation logic, consistency challenges
- **When to add Redis**: leaderboard reads > 50ms, or user_state reads become bottleneck under load
- Redis sorted sets (`ZADD`, `ZRANK`, `ZRANGEBYSCORE`) are a natural fit for leaderboards at scale

### Why Not Document DB
BrainBolt's data is deeply relational — a single answer submission touches 4 tables atomically. Document DBs excel at self-contained documents; our data has cross-references everywhere. PostgreSQL + JSONB gives us document flexibility where needed (choices, tags) with relational integrity where required (scores, streaks, leaderboards).

---

## 7. Session Bounds

### Definition
- A session represents **one sitting** (one continuous play period)
- Starts: on first question request, or explicit "new session" action
- Ends: explicit user action, or **30 minutes of inactivity** (auto-timeout)
- No fixed question limit — truly "infinite" per the problem statement

### What Lives Where
| Data | Scope | Storage |
|---|---|---|
| current_difficulty | User-level (persists) | `user_state` |
| current streak | User-level (persists, decays by day) | `user_state` |
| max streak | User-level (permanent) | `user_state` |
| total score | User-level (lifetime) | `leaderboard_scores` (aggregated from sessions) |
| session score | Per-session | `quiz_sessions` |
| questions answered | Per-session | `quiz_sessions` |
| accuracy | Per-session | `quiz_sessions` (computed from correct/total) |

### Why 30-Minute Timeout
- Long enough for bathroom breaks, phone calls, interruptions
- Short enough that "abandoned" sessions get cleaned up
- Industry standard for web session timeouts (OWASP recommends 15-30 min for medium-risk apps)

---

## 8. Question Non-Repetition

### Mechanism
```
1. Get all question IDs answered in current session: answer_logs.pluck(:question_id)
2. Exclude from query: Question.at_difficulty(N).excluding_ids(answered_ids)
3. Pick random: .order("RANDOM()").first
4. If none at target difficulty → try adjacent levels (+1, -1, +2, -2, +3, -3, +4, -4)
5. If ALL questions exhausted → return "pool exhausted" message
```

### Why Per-Session (Not Lifetime)
- With 150 questions, lifetime non-repetition would exhaust the pool in ~2-3 sessions
- Per-session allows replaying questions in future sessions (which is actually good for learning/retention)
- The shuffled choice order means even repeated questions feel somewhat fresh

### Adjacent-Level Fallback Priority
When no questions remain at the target difficulty, we prefer: **harder first (+1), then easier (-1)**.
This keeps the challenge appropriate — if a user has answered all level-3 questions, they get a level-4 question (stretch challenge) rather than dropping back to level-2.

---

## 9. Edge Cases

| Edge Case | Handling | Rationale |
|---|---|---|
| Double-click / duplicate submit | Idempotency key returns cached result | Industry standard; prevents double-scoring |
| Answer for wrong question | `user_state.last_question_id` mismatch rejects | Prevents gaming by answering easier questions |
| Concurrent requests (multi-tab) | Optimistic locking (`state_version`) raises conflict | One tab wins, other retries |
| Days of inactivity | Streak decays by 1/day on next request | Lazy evaluation; rewards daily engagement |
| Session timeout (30 min) | Auto-end session, start new one | Clean session boundaries |
| All questions at difficulty exhausted | Fallback to adjacent levels | User always gets a question |
| All questions globally exhausted | "Pool exhausted" message | Graceful degradation |
| Difficulty at max (5), correct answer | Stays at 5 (clamped) | Can't exceed boundaries |
| Difficulty at min (1), wrong answer | Stays at 1 (clamped) | Can't go below boundaries |
| Ping-pong difficulty oscillation | By design — user is at their skill boundary | Same target as CAT (~50% success rate) |
| Streak > 10, correct answer | Multiplier still capped at 2.0x | Prevents runaway scores |
| New user, first request | `after_create` initializes user_state + leaderboard entries | No nil errors on first play |
| Bot submitting < 2s answers | Flagged in answer_log, scored normally | Stealth detection for review |
| Invalid answer choice | Rejected with validation error | Server-side choice validation |
| Answer submitted with no question served | `last_question_id` is nil → mismatch error | Must call /next first |
| Leaderboard with zero users | Returns empty array, rank = 1 | Graceful empty state |

---

## References & Sources

### Scoring Systems
- [Kahoot - How Points Work](https://support.kahoot.com/hc/en-us/articles/115002303908-How-points-work)
- [Kahoot Scoring Explained - GamesAdda](https://gamesadda.in/gaming/kahoot-scoring-explained/)
- [Inside Kahoot - Experimenting with Answer Streaks](https://medium.com/inside-kahoot/experimenting-with-answer-streaks-to-help-make-learning-awesome-3b3357e42595)
- [Measuring Trivia Crack Scores - Corona Insights](https://www.coronainsights.com/2015/05/measuring-trivia-crack-scores-the-fourth-in-a-series-of-posts-analyzing-trivia-crack/)

### Adaptive Difficulty & Rating Systems
- [Computerized Adaptive Testing - Wikipedia](https://en.wikipedia.org/wiki/Computerized_adaptive_testing)
- [CAT Complete Guide - Assess.com](https://assess.com/computerized-adaptive-testing/)
- [GMAT Adaptive Testing Algorithm - AnalystPrep](https://analystprep.com/blog/what-you-need-to-know-about-the-gmat-adaptive-testing-algorithm/)
- [What is CAT? - Caveon](https://caveon.com/resource/what-is-computerized-adaptive-testing-cat/)
- [Elo Rating in Adaptive Education - ScienceDirect](https://www.sciencedirect.com/science/article/abs/pii/S036013151630080X)
- [Elo for Task Difficulty in Online Learning - e-mentor](http://www.e-mentor.edu.pl/artykul/index/numer/82/id/1444)
- [Glicko Rating System - Wikipedia](https://en.wikipedia.org/wiki/Glicko_rating_system)
- [Elo and Glicko Systems - Tom Rocks Maths](https://tomrocksmaths.com/2021/07/16/elo-and-glicko-standardised-rating-systems/)

### Streak Systems
- [Win Streak: The Gift That Keeps on Giving - Deconstructor of Fun](https://www.deconstructoroffun.com/blog/2024/8/5/win-streak-the-gift-that-keeps-on-giving)
- [Streak Systems in Match-3 Games - Medium](https://medium.com/@abhayram/the-design-of-streak-systems-in-match-3-games-e9c6787a1a9e)
- [Overwatch Streak Multiplier Adjusted - Dot Esports](https://dotesports.com/overwatch/news/win-loss-streak-overwatch-multiplier-14084)
- [Psychology of Winning Streaks - GameTyrant](https://gametyrant.com/news/the-psychology-of-winning-streaks-in-modern-gaming)
- [Scoring and Bonus Calculations - GameDev.net](https://www.gamedev.net/forums/topic/549170-scoring-and-bonus-calculations/)

### Anti-Cheat & Abuse Prevention
- [How Game Devs Detect and Stop Cheating - Medium](https://medium.com/@amol346bhalerao/how-game-developers-detect-and-stop-cheating-in-real-time-0aa4f1f52e0c)
- [Preventing Cheating in Multiplayer Games - Genieee](https://genieee.com/how-to-prevent-cheating-in-multiplayer-games/)
- [Bot Detection Tools 2025 - DataDome](https://datadome.co/guides/bot-protection/tools/)
- [Bot Detection & Mitigation - HUMAN Security](https://www.humansecurity.com/platform/solutions/bot-detection-mitigation/)
- [Per-Customer Bot Defenses - Cloudflare](https://blog.cloudflare.com/per-customer-bot-defenses/)
- [Bad Bot Protection - Queue-it](https://queue-it.com/bad-bot-protection/)

### Brilliant.org League System
- [Brilliant.org](https://brilliant.org/)
- [Brilliant (website) - Wikipedia](https://en.wikipedia.org/wiki/Brilliant_(website))
