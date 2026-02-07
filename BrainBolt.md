# **BrainBolt \- Adaptive Infinite Quiz Platform**

**A. Problem Statement**

Build an adaptive infinite quiz platform that serves one question at a time. Difficulty increases after correct answers and decreases after wrong answers.  
You must design:

* an basic adaptive algorithm for next determining question based on current user score and streak,  
* a user score/metrics model that reflects edge cases,  
* a streak system where higher streak increases score on correct answers,  
* live leaderboards for total score and current streak.

NOTE: Questions list with varying difficulty can be seeded as a static list.

## **B. Product Requirements**

**Core Flow**

* The system serves exactly one question at a time per user session.  
* Correct answers increase difficulty within bounds.  
* Wrong answers decrease difficulty within bounds.

**Streaks**

* Streak increments on correct answers and resets on incorrect.  
* Streak multiplier affects score.  
* Streak multiplier must be capped.

**Scores/Metrics**

* User score must incorporate:  
  * difficulty weight,  
  * accuracy,  
  * streak multiplier,  
  * \[optional\] recent performance window.

**Live Leaderboards**

* Two live leaderboards:  
  * total user score,  
  * current user streak.  
* Leaderboards must update immediately after each answer and keep showing the current rank of the authenticated user.

**Real-Time**  
Following must update in real time and be reflected in the very next question response:

* user score,  
* current streak,  
* max streak,  
* adaptive difficulty,  
* leaderboard rankings.

**C. Expected Deliverables**

**High-Level Design (HLD)**

* Components (services, DBs, cache, queues).  
* Data flow for nextQuestion, submitAnswer, getUserMetrics.  
* Consistency model and tradeoffs for real-time updates.  
* Scaling strategy for leaderboards.  
* Failure modes and recovery.  
* Observability (metrics/logs/traces).

**Low-Level Design (LLD)**

* Class/module responsibilities.  
* API schemas (request/response).  
* DB schema with indexes.  
* Cache strategy (keys, TTL, invalidation).  
* Pseudocode for adaptive algorithm and score calculation.  
* Leaderboard update strategy.

**Edge Cases**

* Explicit list of adaptive edge cases and how scoring handles them.  
* Include ping-pong and boundary conditions.

**Suggested API Design**

| GET /v1/quiz/nextRequest: userId, optional sessionIdResponse: questionId, difficulty, prompt, choices, sessionId, stateVersion, currentScore, currentStreakPOST /v1/quiz/answerRequest: userId, sessionId, questionId, answer, stateVersion, answerIdempotencyKeyResponse: correct, newDifficulty, newStreak, scoreDelta, totalScore, stateVersion,         leaderboardRankScore, leaderboardRankStreakGET /v1/quiz/metricsResponse: currentDifficulty, streak, maxStreak, totalScore,         accuracy, difficultyHistogram, recentPerformanceGET /v1/leaderboard/scoreResponse: top N users by total scoreGET /v1/leaderboard/streakResponse: top N users by max streak |
| :---- |

**Suggested Data Model**

| users (id, createdAt)questions (id, difficulty, prompt, choices, correctAnswerHash, tags)user\_state (userId, currentDifficulty, streak, maxStreak, totalScore, lastQuestionId, lastAnswerAt, stateVersion)answer\_log (id, userId, questionId, difficulty, answer, correct, scoreDelta, streakAtAnswer, answeredAt)leaderboard\_score (userId, totalScore, updatedAt)leaderboard\_streak (userId, maxStreak, updatedAt) |
| :---- |

**Caching Expectations**

* Cache user state in Redis.  
* Cache question pools per difficulty.  
* Explain invalidation strategy and how real-time updates are guaranteed.  
* Evaluate which metrics data can be cached.

**Containerization \+ Resource Constraints**

* Dockerized application \+ services (if any).  
* Provide a Dockerfile and docker-compose (or equivalent).  
* Create a report on requests load that your resource limits are able to handle.

**Load Tests**

| Run a load test against:GET /v1/quiz/nextPOST /v1/quiz/answerGET /v1/quiz/metrics GET /v1/leaderboard/score GET /v1/leaderboard/streakProvide:\- load test tool/script and assumptions for relative load of APIs,\- configuration (users, duration, request mix),\- results (p50/p95/p99 latency, error rate, throughput, CPU usage, Memory usage, RPM stats),\- exact command or script. |
| :---- |

**Non-Functional Requirements**

* Strong consistency for streak and score updates per user.  
* Idempotent submitAnswer.  
* Rate limiting to avoid abuse.  
* Stateless app servers.

**Few Edge Cases You Must Handle**

* Streak reset on wrong answer  
* Streak decay after inactivity.  
* Duplicate answer submission should not update streak twice (idempotency).

**D. Evaluation Rubric**

* HLD clarity and scalability (25%)  
* LLD rigor and correctness (25%)  
* Functional Requirements (25%)  
* Edge case handling (15%)  
* Operational concerns and real-time correctness (10%)