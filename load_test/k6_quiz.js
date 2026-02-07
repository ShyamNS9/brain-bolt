import http from "k6/http";
import { check, sleep } from "k6";
import { Rate, Trend } from "k6/metrics";

// ─── Configuration ──────────────────────────────────────────────────────────
const BASE_URL = __ENV.BASE_URL || "http://localhost:3000";
const USER_COUNT = parseInt(__ENV.USER_COUNT || "50");
const PASSWORD = "loadtest123";

// ─── Custom Metrics ─────────────────────────────────────────────────────────
const errorRate = new Rate("errors");
const nextQuestionDuration = new Trend("next_question_duration", true);
const answerDuration = new Trend("answer_duration", true);
const leaderboardDuration = new Trend("leaderboard_duration", true);
const metricsDuration = new Trend("metrics_duration", true);

// ─── Test Stages ────────────────────────────────────────────────────────────
//  Ramp up to 20 VUs over 30s, hold 20 for 1m, ramp to 50 for 1m,
//  hold 50 for 1m, ramp down over 30s.
export const options = {
  stages: [
    { duration: "30s", target: 20 },
    { duration: "1m", target: 20 },
    { duration: "30s", target: 50 },
    { duration: "1m", target: 50 },
    { duration: "30s", target: 0 },
  ],
  thresholds: {
    http_req_duration: ["p(95)<500"], // 95% of requests under 500ms
    errors: ["rate<0.05"],            // Error rate under 5%
  },
};

// ─── Setup: Login all test users and store cookies ──────────────────────────
export function setup() {
  const sessions = [];

  for (let i = 0; i < USER_COUNT; i++) {
    // Step 1: GET sign_in page to get CSRF token
    const loginPage = http.get(`${BASE_URL}/users/sign_in`);
    const csrfToken = loginPage.html().find('meta[name="csrf-token"]').attr("content");

    if (!csrfToken) {
      console.warn(`User ${i}: Could not get CSRF token, skipping`);
      continue;
    }

    // Step 2: POST sign_in with credentials
    const loginRes = http.post(
      `${BASE_URL}/users/sign_in`,
      {
        "user[email]": `loadtest${i}@example.com`,
        "user[password]": PASSWORD,
        authenticity_token: csrfToken,
      },
      { redirects: 0 }
    );

    if (loginRes.status === 302 || loginRes.status === 200) {
      // Extract session cookies
      const cookies = loginRes.cookies;
      const cookieJar = {};
      for (const [name, values] of Object.entries(cookies)) {
        cookieJar[name] = values[0].value;
      }
      sessions.push({ userId: i, cookies: cookieJar });
    } else {
      console.warn(`User ${i}: Login failed with status ${loginRes.status}`);
    }
  }

  console.log(`Logged in ${sessions.length} / ${USER_COUNT} test users`);
  return { sessions };
}

// ─── Main Test: Simulate quiz gameplay ──────────────────────────────────────
export default function (data) {
  const { sessions } = data;
  if (sessions.length === 0) return;

  // Each VU picks a random user session
  const session = sessions[Math.floor(Math.random() * sessions.length)];

  // Build cookie header
  const cookieStr = Object.entries(session.cookies)
    .map(([k, v]) => `${k}=${v}`)
    .join("; ");

  const jsonHeaders = {
    "Content-Type": "application/json",
    Accept: "application/json",
    Cookie: cookieStr,
  };

  const getHeaders = {
    Accept: "application/json",
    Cookie: cookieStr,
  };

  // ── Step 1: Get next question (60% of real traffic) ──
  const nextRes = http.get(`${BASE_URL}/v1/quiz/next`, { headers: getHeaders });
  nextQuestionDuration.add(nextRes.timings.duration);
  const nextOk = check(nextRes, {
    "next_question: status 200": (r) => r.status === 200,
    "next_question: has question_id": (r) => {
      try { return JSON.parse(r.body).question_id !== undefined; } catch { return false; }
    },
  });
  errorRate.add(!nextOk);

  if (nextRes.status !== 200) {
    sleep(1);
    return;
  }

  const question = JSON.parse(nextRes.body);
  sleep(Math.random() * 2 + 1); // Simulate 1-3s thinking time

  // ── Step 2: Submit answer (25% of real traffic) ──
  // Pick a random choice (simulates mix of correct/wrong)
  const randomChoice = question.choices[Math.floor(Math.random() * question.choices.length)];

  const answerPayload = JSON.stringify({
    question_id: question.question_id,
    selected_answer: randomChoice,
    idempotency_key: `k6-${session.userId}-${Date.now()}-${Math.random().toString(36).slice(2)}`,
  });

  const answerRes = http.post(`${BASE_URL}/v1/quiz/answer`, answerPayload, {
    headers: jsonHeaders,
  });
  answerDuration.add(answerRes.timings.duration);
  const answerOk = check(answerRes, {
    "answer: status 200": (r) => r.status === 200,
    "answer: has correct field": (r) => {
      try { return JSON.parse(r.body).correct !== undefined; } catch { return false; }
    },
  });
  errorRate.add(!answerOk);

  sleep(Math.random() + 0.5); // Brief pause

  // ── Step 3: Check leaderboard (10% of real traffic) ──
  if (Math.random() < 0.4) {
    const lbRes = http.get(`${BASE_URL}/v1/leaderboard/score`, { headers: getHeaders });
    leaderboardDuration.add(lbRes.timings.duration);
    const lbOk = check(lbRes, {
      "leaderboard: status 200": (r) => r.status === 200,
    });
    errorRate.add(!lbOk);
  }

  // ── Step 4: Check metrics (5% of real traffic) ──
  if (Math.random() < 0.2) {
    const metricsRes = http.get(`${BASE_URL}/v1/quiz/metrics`, { headers: getHeaders });
    metricsDuration.add(metricsRes.timings.duration);
    const metricsOk = check(metricsRes, {
      "metrics: status 200": (r) => r.status === 200,
    });
    errorRate.add(!metricsOk);
  }

  sleep(Math.random() + 0.5); // Pause before next iteration
}
