# PetGuard AI — Backend API Contract v1

**Version:** 1.0.0  
**Base URL:** `https://api.petguardai.com/v1`  
**Auth:** Supabase JWT (Bearer token in `Authorization` header)  
**Content-Type:** `application/json` (except upload endpoints using `multipart/form-data`)  
**Date:** 2026-05-23

---

## Table of Contents

1. [Authentication](#1-authentication)
2. [Versioning & Headers](#2-versioning--headers)
3. [Error Model](#3-error-model)
4. [Endpoint: Create Signed Upload URL](#4-create-signed-upload-url)
5. [Endpoint: Create Analysis Job](#5-create-analysis-job)
6. [Endpoint: Poll Analysis Job](#6-poll-analysis-job)
7. [Endpoint: Fetch Analysis Result](#7-fetch-analysis-result)
8. [Endpoint: List Pets](#8-list-pets)
9. [Endpoint: Create Pet](#9-create-pet)
10. [Endpoint: Update Pet](#10-update-pet)
11. [Endpoint: Delete Pet](#11-delete-pet)
12. [Endpoint: List Analysis History](#12-list-analysis-history)
13. [Endpoint: List Nearby Clinics](#13-list-nearby-clinics)
14. [Endpoint: Save Consent Event](#14-save-consent-event)
15. [Triage Result JSON Schema](#15-triage-result-json-schema)
16. [Retry Strategy](#16-retry-strategy)
17. [Security](#17-security)
18. [Client Resilience](#18-client-resilience)

---

## 1. Authentication

All endpoints except the docs root require authentication via a Supabase-issued JWT.

```
Authorization: Bearer eyJhbGciOiJIUzI1NiIs...
```

**Token lifecycle:**
- Access token: 1 hour (refresh via Supabase SDK)
- Refresh token: 30 days
- On 401, the client must attempt token refresh; if refresh fails, sign the user out.

**Row-Level Security (RLS):** Every query is scoped to `auth.uid()` server-side. The client never sends a `user_id` explicitly — it is derived from the JWT.

---

## 2. Versioning & Headers

| Header | Required | Value |
|--------|----------|-------|
| `Authorization` | Yes (most) | `Bearer <jwt>` |
| `Content-Type` | Yes | `application/json` |
| `X-Client-Version` | No | e.g. `1.0.0` |
| `X-Idempotency-Key` | No (idempotent POSTs) | UUID v4 |

URL-based versioning: `/v1/`, `/v2/`, etc. Breaking changes require a major version bump.

---

## 3. Error Model

All error responses follow a single structure.

```json
{
  "error": {
    "code": "ANALYSIS_NOT_FOUND",
    "message": "The requested analysis job does not exist.",
    "details": [
      {
        "field": "analysis_id",
        "reason": "no matching record"
      }
    ],
    "request_id": "req_abc123"
  }
}
```

**Standard error codes:**

| Code | HTTP | Meaning |
|------|------|---------|
| `UNAUTHORIZED` | 401 | Missing or invalid JWT |
| `FORBIDDEN` | 403 | RLS blocked the operation |
| `NOT_FOUND` | 404 | Resource does not exist |
| `VALIDATION_ERROR` | 422 | Request body failed validation |
| `CONSENT_REQUIRED` | 403 | User has not granted media consent |
| `RATE_LIMITED` | 429 | Too many requests |
| `ANALYSIS_FAILED` | 422 | AI processing failed |
| `ANALYSIS_TIMEOUT` | 408 | AI processing exceeded time limit |
| `UPLOAD_TOO_LARGE` | 413 | Media exceeds size limit |
| `UNSUPPORTED_MEDIA_TYPE` | 415 | Media format not supported |
| `INTERNAL_ERROR` | 500 | Unexpected server error |
| `SERVICE_UNAVAILABLE` | 503 | Backend temporarily unavailable |

---

## 4. Create Signed Upload URL

Generates a time-limited, single-use signed URL so the client can upload media directly to Supabase Storage without proxying through the API server.

**Requires Auth:** Yes  
**Requires Consent:** Yes (media_sharing_consent must be active)

```
POST /v1/pets/{pet_id}/media/upload-url
```

**Path Parameters:**
| Name | Type | Required | Description |
|------|------|----------|-------------|
| `pet_id` | UUID | Yes | The pet this media belongs to |

**Request Body:**
```json
{
  "file_name": "buddy_limping.jpg",
  "content_type": "image/jpeg",
  "file_size_bytes": 2048576,
  "media_type": "image"
}
```

**Response 201:**
```json
{
  "upload_url": "https://<project>.supabase.co/storage/v1/object/upload/sign/...",
  "storage_path": "private/media/{user_id}/{pet_id}/{analysis_id}/buddy_limping.jpg",
  "expires_at": "2026-05-23T10:35:00Z",
  "headers": {
    "Content-Type": "image/jpeg",
    "x-upsert": "true"
  }
}
```

**Client flow:**
1. `POST /pets/{pet_id}/media/upload-url`
2. `PUT` the raw file bytes to `upload_url` with the provided `Content-Type` header
3. Proceed to `POST /pets/{pet_id}/analyses` with the `storage_path`

**Constraints:**
- Max file size: 20 MB
- Supported types: `image/jpeg`, `image/png`, `image/heic`, `video/mp4`, `video/quicktime`
- Signed URL expires after 5 minutes
- One active upload URL per analysis session

---

## 5. Create Analysis Job

Submits a triage analysis job for processing by the Python AI worker.

**Requires Auth:** Yes  
**Requires Consent:** Yes

```
POST /v1/pets/{pet_id}/analyses
```

**Path Parameters:**
| Name | Type | Required | Description |
|------|------|----------|-------------|
| `pet_id` | UUID | Yes | The pet to analyze |

**Request Body:**
```json
{
  "storage_path": "private/media/.../buddy_limping.jpg",
  "media_type": "image",
  "symptoms": [
    {
      "category": "appetite",
      "question": "Has your pet's appetite changed recently?",
      "answer": "Not eating at all",
      "severity": 3
    },
    {
      "category": "mobility",
      "question": "Is your pet showing any signs of discomfort when moving?",
      "answer": "Slight limp or stiffness",
      "severity": 1
    }
  ],
  "pet_context": {
    "species": "dog",
    "breed": "Golden Retriever",
    "age_years": 4,
    "weight_kg": 30.0
  },
  "idempotency_key": "uuid-v4"
}
```

**Response 201:**
```json
{
  "analysis_id": "b3f1a2c4-...",
  "status": "queued",
  "created_at": "2026-05-23T10:00:00Z",
  "estimated_completion_seconds": 30
}
```

**Processing pipeline:**
```
[Client] → POST /analyses → [API] → INSERT analysis row (status=queued)
                                     → Enqueue job (Supabase Edge Function / PG Net)
                                     → [Python Worker] picks up job
                                     → Downloads media from private bucket
                                     → Runs inference
                                     → Writes result to analysis_results table
                                     → Updates analysis.status = completed
[Client] polls GET /analyses/{id} until status = completed | failed | timeout
```

---

## 6. Poll Analysis Job

Returns the current status of an analysis job.

**Requires Auth:** Yes

```
GET /v1/analyses/{analysis_id}
```

**Path Parameters:**
| Name | Type | Required | Description |
|------|------|----------|-------------|
| `analysis_id` | UUID | Yes | The analysis job ID |

**Response 200:**
```json
{
  "analysis_id": "b3f1a2c4-...",
  "pet_id": "d5e6f7a8-...",
  "status": "processing",
  "status_message": "AI model is evaluating symptoms...",
  "created_at": "2026-05-23T10:00:00Z",
  "started_at": "2026-05-23T10:00:05Z",
  "completed_at": null,
  "estimated_completion_seconds": 25
}
```

**Valid statuses:** `queued`, `processing`, `completed`, `failed`, `timeout`, `cancelled`

**Polling guidance:** See [Retry Strategy](#16-retry-strategy).

---

## 7. Fetch Analysis Result

Retrieves the full triage result once the analysis is `completed`.

**Requires Auth:** Yes

```
GET /v1/analyses/{analysis_id}/result
```

**Response 200:** See [Triage Result JSON Schema](#15-triage-result-json-schema).

**Response 202 (still processing):**
```json
{
  "analysis_id": "b3f1a2c4-...",
  "status": "processing",
  "retry_after_seconds": 5
}
```

**Response 404:** Analysis not found or belongs to another user (RLS).

**Response 422:** Analysis exists but status is `failed` or `timeout`.

---

## 8. List Pets

Returns all pets for the authenticated user.

**Requires Auth:** Yes

```
GET /v1/pets
```

**Query Parameters:**
| Name | Type | Required | Default | Description |
|------|------|----------|---------|-------------|
| `species` | string | No | — | Filter by `dog` or `cat` |
| `sort` | string | No | `created_at` | Sort field |
| `order` | string | No | `desc` | `asc` or `desc` |
| `limit` | integer | No | 20 | Max 50 |
| `offset` | integer | No | 0 | Pagination offset |

**Response 200:**
```json
{
  "pets": [
    {
      "id": "d5e6f7a8-...",
      "name": "Buddy",
      "species": "dog",
      "breed": "Golden Retriever",
      "age_years": 4,
      "weight_kg": 30.0,
      "photo_url": null,
      "notes": "",
      "created_at": "2026-01-15T08:00:00Z",
      "updated_at": "2026-05-20T14:30:00Z"
    }
  ],
  "total": 1,
  "limit": 20,
  "offset": 0
}
```

---

## 9. Create Pet

**Requires Auth:** Yes

```
POST /v1/pets
```

**Request Body:**
```json
{
  "name": "Buddy",
  "species": "dog",
  "breed": "Golden Retriever",
  "age_years": 4,
  "weight_kg": 30.0,
  "notes": "Allergic to chicken"
}
```

**Response 201:** The created pet object (same shape as list item).

**Validation:**
- `name`: required, 1–50 characters
- `species`: required, `dog` or `cat`
- `breed`: optional, max 50 characters
- `age_years`: optional, 0–40
- `weight_kg`: optional, 0.1–200.0

---

## 10. Update Pet

**Requires Auth:** Yes

```
PUT /v1/pets/{pet_id}
```

**Request Body:** Any subset of create-pet fields (partial update).

**Response 200:** The updated pet object.

**Pet photo uploads** are handled separately via the signed-upload-url pattern (the client updates `photo_url` with the resulting `storage_path` after upload).

---

## 11. Delete Pet

**Requires Auth:** Yes

```
DELETE /v1/pets/{pet_id}
```

**Response 204:** No content.

**Cascade:** Deleting a pet soft-deletes all its analysis records and associated media.

---

## 12. List Analysis History

Returns paginated analysis history for the authenticated user.

**Requires Auth:** Yes

```
GET /v1/analyses
```

**Query Parameters:**
| Name | Type | Required | Default | Description |
|------|------|----------|---------|-------------|
| `pet_id` | UUID | No | — | Filter to a specific pet |
| `status` | string | No | — | `completed`, `failed`, etc. |
| `risk_level` | string | No | — | Filter results by risk |
| `sort` | string | No | `created_at` | |
| `order` | string | No | `desc` | |
| `limit` | integer | No | 20 | Max 50 |
| `offset` | integer | No | 0 | |

**Response 200:**
```json
{
  "analyses": [
    {
      "analysis_id": "b3f1a2c4-...",
      "pet_id": "d5e6f7a8-...",
      "pet_name": "Buddy",
      "status": "completed",
      "risk_level": "moderate",
      "visible_signals_summary": ["Mild changes in behavior"],
      "created_at": "2026-05-23T10:00:00Z",
      "completed_at": "2026-05-23T10:00:32Z"
    }
  ],
  "total": 1,
  "limit": 20,
  "offset": 0
}
```

---

## 13. List Nearby Clinics

**Requires Auth:** Yes

```
GET /v1/clinics
```

**Query Parameters:**
| Name | Type | Required | Description |
|------|------|----------|-------------|
| `lat` | float | Yes | Latitude |
| `lng` | float | Yes | Longitude |
| `radius_km` | float | No (default 10) | Search radius (max 50) |
| `emergency_only` | bool | No (default false) | 24h emergency clinics only |
| `limit` | integer | No (default 10) | Max 20 |

**Response 200:**
```json
{
  "clinics": [
    {
      "id": "c1e2a3b4-...",
      "name": "City Paws Animal Hospital",
      "address": "123 Main St, Anytown",
      "phone_number": "+1-555-0100",
      "latitude": 37.7749,
      "longitude": -122.4194,
      "rating": 4.7,
      "total_ratings": 243,
      "distance_km": 1.2,
      "is_emergency": false,
      "opening_hours": "Mon–Fri 8:00–18:00, Sat 9:00–14:00",
      "is_open_now": true,
      "place_id": "ChIJ..."
    }
  ],
  "search_center": { "lat": 37.7749, "lng": -122.4194 },
  "total": 3
}
```

---

## 14. Save Consent Event

Logs a consent grant or revocation event for audit purposes.

**Requires Auth:** Yes

```
POST /v1/consent-events
```

**Request Body:**
```json
{
  "event_type": "granted",
  "scope": "media_sharing",
  "client_version": "1.0.0",
  "platform": "ios"
}
```

**Response 201:**
```json
{
  "consent_event_id": "e1f2a3b4-...",
  "user_id": "(derived from JWT)",
  "event_type": "granted",
  "scope": "media_sharing",
  "recorded_at": "2026-05-23T10:00:00Z"
}
```

**Event types:** `granted`, `revoked`

**Audit trail:** Consent events are immutable once written. The API checks the most recent consent event for the user before allowing media operations.

---

## 15. Triage Result JSON Schema

### `GET /v1/analyses/{analysis_id}/result` → 200

```json
{
  "analysis_id": "b3f1a2c4-...",
  "pet_id": "d5e6f7a8-...",
  "status": "completed",

  "risk_level": "moderate",

  "visible_signals": [
    {
      "signal": "Slight right-hind-limb favoring during gait",
      "confidence": 0.87,
      "source": "video_analysis",
      "body_region": "hind_limb_right"
    },
    {
      "signal": "Reduced appetite pattern reported",
      "confidence": null,
      "source": "questionnaire",
      "body_region": null
    }
  ],

  "question_based_risks": [
    {
      "category": "mobility",
      "risk_level": "moderate",
      "explanation": "Reported limp/stiffness combined with video analysis suggests mild musculoskeletal issue."
    },
    {
      "category": "appetite",
      "risk_level": "moderate",
      "explanation": "Reduced food intake reported; may indicate pain-related appetite suppression."
    }
  ],

  "uncertainty_notes": [
    {
      "category": "overall",
      "note": "This assessment is based on a single observation point. Conditions can change rapidly. This is not a diagnosis."
    },
    {
      "category": "video_quality",
      "note": "Video angle was suboptimal for full gait analysis. A side-view video would improve confidence."
    }
  ],

  "next_actions": [
    {
      "priority": 1,
      "action": "Schedule a non-emergency veterinary appointment within 48 hours",
      "urgency": "within_48h"
    },
    {
      "priority": 2,
      "action": "Restrict activity — avoid stairs, jumping, and long walks",
      "urgency": "immediate"
    },
    {
      "priority": 3,
      "action": "Monitor for worsening symptoms; if condition deteriorates seek emergency care",
      "urgency": "ongoing"
    }
  ],

  "training_tips": [
    {
      "title": "Gentle Range-of-Motion Exercises",
      "description": "While your pet is resting, gently move the affected leg through its natural range of motion 3–5 times per session. Stop if your pet shows pain.",
      "applicable_species": ["dog"],
      "caution": "Do not perform if your pet vocalizes or resists."
    }
  ],

  "needs_human_vet_review": false,

  "metadata": {
    "model_name": "petguard-triage-v2",
    "model_version": "2.1.0",
    "processing_time_ms": 3245,
    "media_analyzed": true,
    "question_count": 8,
    "completed_at": "2026-05-23T10:00:32Z"
  }
}
```

### Field Specifications

| Field | Type | Nullable | Description |
|-------|------|----------|-------------|
| `risk_level` | string enum | No | `low`, `moderate`, `high`, `emergency` |
| `visible_signals` | array | No | May be empty |
| `visible_signals[].signal` | string | No | Human-readable observation |
| `visible_signals[].confidence` | float \| null | Yes | 0.0–1.0 from AI; null for questionnaire-sourced |
| `visible_signals[].source` | string | No | `video_analysis`, `image_analysis`, `questionnaire` |
| `visible_signals[].body_region` | string \| null | Yes | Anatomical region if applicable |
| `question_based_risks` | array | No | May be empty |
| `question_based_risks[].category` | string | No | Maps to `SymptomCategory` enum |
| `question_based_risks[].risk_level` | string | No | Per-category risk |
| `question_based_risks[].explanation` | string | No | Why this risk level was assigned |
| `uncertainty_notes` | array | No | Minimum 1 entry |
| `uncertainty_notes[].category` | string | No | `overall`, `video_quality`, `image_quality`, `insufficient_data`, `model_limitation` |
| `uncertainty_notes[].note` | string | No | Plain-language caveat |
| `next_actions` | array | No | Sorted by priority ascending |
| `next_actions[].priority` | integer | No | 1 = most important |
| `next_actions[].action` | string | No | Human-readable instruction |
| `next_actions[].urgency` | string | No | `immediate`, `within_2h`, `within_24h`, `within_48h`, `ongoing` |
| `training_tips` | array | Yes | Null or empty |
| `training_tips[].title` | string | No | Short heading |
| `training_tips[].description` | string | No | How-to text |
| `training_tips[].applicable_species` | array | No | `["dog"]`, `["cat"]`, `["dog","cat"]` |
| `training_tips[].caution` | string \| null | Yes | Safety warning |
| `needs_human_vet_review` | boolean | No | AI confidence flag |
| `metadata.model_name` | string | No | Model identifier |
| `metadata.model_version` | string | No | SemVer |
| `metadata.processing_time_ms` | integer | No | Round-trip inference time |
| `metadata.media_analyzed` | boolean | No | Whether media was successfully processed |
| `metadata.question_count` | integer | No | Number of questions submitted |
| `metadata.completed_at` | ISO 8601 | No | When inference finished |

---

## 16. Retry Strategy

### Signed Upload URL → PUT to Storage

| Attempt | Delay | Strategy |
|---------|-------|----------|
| 1 | — | Initial |
| 2 | 1s + jitter | Retry on network error / 5xx |
| 3 | 3s + jitter | Retry on network error / 5xx |

- Max 3 attempts total
- On 413 / 415 → fail immediately (do not retry)
- On 403 → fail immediately (signed URL expired)

### Analysis Job Polling

```
GET /v1/analyses/{id}
```

| State | Delay before next poll |
|-------|------------------------|
| `queued` | 3 seconds |
| `processing` | 2s → 4s → 6s → 10s → 15s → 30s (capped) |
| `completed` | Stop polling |
| `failed` / `timeout` | Stop polling, show error |

- Max polling duration: 120 seconds (hard timeout)
- Client shows progressive status updates

### General API Calls (non-upload)

| Attempt | Delay | Strategy |
|---------|-------|----------|
| 1 | — | Initial |
| 2 | 500ms + jitter | Retry on 429 / 5xx |
| 3 | 2s + jitter | Retry on 429 / 5xx |
| 4 | 5s + jitter | Retry on 429 / 5xx |

- Max 4 attempts
- 4xx errors (except 429) are NOT retried
- Jitter: ±25% random variation on delay

---

## 17. Security

### Storage

- **Bucket:** `private` — Supabase private bucket, not publicly accessible
- **Access:** Signed URLs only, generated server-side, scoped to `{user_id}/{pet_id}/{analysis_id}/`
- **Expiry:** Signed URLs expire in 5 minutes
- **Cleanup:** Media is deleted 72 hours after analysis completes (configurable)

### API Keys

- **No API keys in the client app.** All auth flows through Supabase Auth JWT.
- The Python worker uses service-role keys that are never exposed to the client.
- Third-party API keys (Google Places, etc.) are server-side only.

### Row-Level Security (RLS)

```
-- Example RLS policy for pets table
CREATE POLICY "Users can only access their own pets"
ON pets
FOR ALL
USING (auth.uid() = user_id);
```

Every table containing user data has equivalent RLS policies. The `user_id` column is set via a database trigger on insert using `auth.uid()`.

### Data in Transit

- All connections use TLS 1.3
- Certificate pinning recommended on the client (not yet implemented — see TODO)

### Consent Enforcement

- `POST /pets/{pet_id}/media/upload-url` checks `consent_events` table for an active `granted` event before issuing a signed URL.
- `POST /pets/{pet_id}/analyses` re-verifies consent before enqueuing the analysis job.

---

## 18. Client Resilience

### Handling Missing / Null Fields

The Swift client must treat **all** response fields as potentially absent:

- `training_tips` → `[]` or `nil` → treat as no tips available
- `visible_signals[].confidence` → `nil` when source is `questionnaire`
- `visible_signals[].body_region` → `nil` when not spatially localizable
- `training_tips[].caution` → `nil` → no warning displayed
- `uncertainty_notes` → minimum 1 entry guaranteed, but client must handle empty gracefully
- `pet.photo_url` → `null` → show placeholder

### Offline Behavior

- The client **does not** queue operations for offline. All operations require network.
- On network loss, show an appropriate error state with a retry button.

### Idempotency

Analysis creation supports idempotency keys. If the client retries a `POST /analyses` with the same `idempotency_key`, the server returns the existing job rather than creating a duplicate.

---

## Appendix A: Database Schema Overview

```sql
-- Supabase Postgres tables (for reference)

users (managed by Supabase Auth)
  id uuid PK
  email text
  ...

pets
  id uuid PK DEFAULT gen_random_uuid()
  user_id uuid FK → auth.users NOT NULL
  name text NOT NULL
  species text NOT NULL CHECK (species IN ('dog','cat'))
  breed text
  age_years integer CHECK (age_years >= 0 AND age_years <= 40)
  weight_kg real CHECK (weight_kg >= 0.1 AND weight_kg <= 200.0)
  photo_url text
  notes text
  created_at timestamptz DEFAULT now()
  updated_at timestamptz DEFAULT now()
  deleted_at timestamptz  -- soft delete

analyses
  id uuid PK DEFAULT gen_random_uuid()
  pet_id uuid FK → pets NOT NULL
  user_id uuid FK → auth.users NOT NULL
  status text NOT NULL DEFAULT 'queued'
  status_message text
  storage_path text
  media_type text
  symptoms jsonb
  idempotency_key uuid UNIQUE
  created_at timestamptz DEFAULT now()
  started_at timestamptz
  completed_at timestamptz
  estimated_completion_seconds integer

analysis_results
  id uuid PK DEFAULT gen_random_uuid()
  analysis_id uuid FK → analyses UNIQUE NOT NULL
  result_json jsonb NOT NULL
  created_at timestamptz DEFAULT now()

consent_events
  id uuid PK DEFAULT gen_random_uuid()
  user_id uuid FK → auth.users NOT NULL
  event_type text NOT NULL CHECK (event_type IN ('granted','revoked'))
  scope text NOT NULL DEFAULT 'media_sharing'
  client_version text
  platform text
  recorded_at timestamptz DEFAULT now()

clinics (populated via periodic Places API sync)
  id uuid PK DEFAULT gen_random_uuid()
  name text NOT NULL
  address text
  phone_number text
  latitude real NOT NULL
  longitude real NOT NULL
  rating real
  total_ratings integer
  is_emergency boolean DEFAULT false
  opening_hours text
  place_id text UNIQUE
  updated_at timestamptz DEFAULT now()
```

## Appendix B: Python Worker Interface

The Python AI worker consumes jobs from the `analyses` table (status = `queued`) and writes structured JSON to `analysis_results`. The worker:

1. **Polls** `analyses` WHERE status = `queued` ORDER BY created_at LIMIT 1
2. **Updates** status to `processing`, sets `started_at`
3. **Downloads** media from `storage_path` using service-role key
4. **Runs inference** (media → vision model; symptoms → structured prompt → LLM)
5. **Validates** output against the triage result JSON schema
6. **Writes** result to `analysis_results`
7. **Updates** analysis `status` to `completed`, sets `completed_at`

On failure: sets `status` to `failed` with a `status_message`.

---

**End of API Contract v1**
