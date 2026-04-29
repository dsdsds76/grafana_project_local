"""
Python Log & Trace Generator Application
Generates logs, traces, and metrics with a 5% error rate.
Instrumented with OpenTelemetry for export via OTLP to Grafana Alloy.
"""

import logging
import random
import time
import asyncio
import uuid
from contextlib import asynccontextmanager

from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import JSONResponse
from opentelemetry import trace
from opentelemetry.trace import StatusCode
from prometheus_client import (
    Counter,
    Histogram,
    generate_latest,
    CONTENT_TYPE_LATEST,
)
from starlette.responses import Response

# ---------------------------------------------------------------------------
# Logging setup — structured, with trace-context fields injected by OTEL
# ---------------------------------------------------------------------------
logging.basicConfig(
    level=logging.INFO,
    format=(
        "%(asctime)s %(levelname)s [%(name)s] "
        "[trace_id=%(otelTraceID)s span_id=%(otelSpanID)s] "
        "%(message)s"
    ),
)
logger = logging.getLogger("python-log-generator")

# ---------------------------------------------------------------------------
# OpenTelemetry tracer
# ---------------------------------------------------------------------------
tracer = trace.get_tracer("python-log-generator", "1.0.0")

# ---------------------------------------------------------------------------
# Prometheus metrics (scraped by Alloy)
# ---------------------------------------------------------------------------
REQUEST_COUNT = Counter(
    "app_requests_total",
    "Total HTTP requests",
    ["method", "endpoint", "status"],
)
REQUEST_LATENCY = Histogram(
    "app_request_duration_seconds",
    "Request latency in seconds",
    ["method", "endpoint"],
)
ERROR_COUNT = Counter(
    "app_errors_total",
    "Total application errors",
    ["endpoint", "error_type"],
)

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
ERROR_RATE = 0.05  # 5 %
SIMULATED_USERS = [
    "alice", "bob", "charlie", "diana", "eve",
    "frank", "grace", "heidi", "ivan", "judy",
]
SIMULATED_ACTIONS = [
    "login", "logout", "view_dashboard", "update_profile",
    "create_report", "delete_item", "export_data", "import_data",
    "change_password", "send_notification",
]

# ---------------------------------------------------------------------------
# Background task — periodic log / trace generation
# ---------------------------------------------------------------------------
async def background_generator():
    """Continuously generate synthetic logs and traces."""
    while True:
        try:
            user = random.choice(SIMULATED_USERS)
            action = random.choice(SIMULATED_ACTIONS)

            with tracer.start_as_current_span(
                "background_task",
                attributes={
                    "user": user,
                    "action": action,
                    "task.type": "periodic_generation",
                },
            ) as span:
                delay = random.uniform(0.01, 0.5)
                await asyncio.sleep(delay)

                if random.random() < ERROR_RATE:
                    error_msg = (
                        f"Background task failed for user={user} action={action}"
                    )
                    logger.error(error_msg)
                    span.set_status(StatusCode.ERROR, error_msg)
                    span.record_exception(RuntimeError(error_msg))
                    ERROR_COUNT.labels(
                        endpoint="background_task",
                        error_type="RuntimeError",
                    ).inc()
                else:
                    logger.info(
                        "Background task completed: user=%s action=%s duration=%.3fs",
                        user, action, delay,
                    )

        except Exception:
            logger.exception("Unexpected error in background generator")

        await asyncio.sleep(random.uniform(1, 5))


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Start background generator on startup, cancel on shutdown."""
    task = asyncio.create_task(background_generator())
    logger.info("Application started — background generator running")
    yield
    task.cancel()
    logger.info("Application shutting down")


# ---------------------------------------------------------------------------
# FastAPI application
# ---------------------------------------------------------------------------
app = FastAPI(
    title="Python Log & Trace Generator",
    version="1.0.0",
    lifespan=lifespan,
)


@app.middleware("http")
async def metrics_middleware(request: Request, call_next):
    start = time.perf_counter()
    response = await call_next(request)
    duration = time.perf_counter() - start

    endpoint = request.url.path
    REQUEST_COUNT.labels(
        method=request.method,
        endpoint=endpoint,
        status=response.status_code,
    ).inc()
    REQUEST_LATENCY.labels(
        method=request.method,
        endpoint=endpoint,
    ).observe(duration)
    return response


@app.get("/")
async def root():
    logger.info("Root endpoint accessed")
    return {"message": "Python Log & Trace Generator", "status": "running"}


@app.get("/health")
async def health():
    return {"status": "healthy"}


@app.get("/process")
async def process():
    request_id = str(uuid.uuid4())

    with tracer.start_as_current_span(
        "process_request",
        attributes={"request.id": request_id},
    ) as parent_span:

        with tracer.start_as_current_span("validate_input", attributes={"step": "validation"}):
            await asyncio.sleep(random.uniform(0.01, 0.05))
            logger.info("Request %s: input validated", request_id)

        with tracer.start_as_current_span("process_data", attributes={"step": "processing"}) as proc_span:
            delay = random.uniform(0.05, 0.3)
            await asyncio.sleep(delay)
            proc_span.set_attribute("processing.duration_ms", int(delay * 1000))
            logger.info("Request %s: data processed in %.0fms", request_id, delay * 1000)

        with tracer.start_as_current_span("enrich_data", attributes={"step": "enrichment"}) as enrich_span:
            await asyncio.sleep(random.uniform(0.01, 0.1))
            if random.random() < ERROR_RATE:
                error_msg = f"Enrichment failed for request {request_id}"
                logger.error(error_msg)
                enrich_span.set_status(StatusCode.ERROR, error_msg)
                enrich_span.record_exception(ValueError(error_msg))
                parent_span.set_status(StatusCode.ERROR, error_msg)
                ERROR_COUNT.labels(endpoint="/process", error_type="ValueError").inc()
                raise HTTPException(status_code=500, detail=error_msg)

        with tracer.start_as_current_span("store_result", attributes={"step": "storage"}):
            await asyncio.sleep(random.uniform(0.01, 0.08))
            logger.info("Request %s: result stored", request_id)

    return {"request_id": request_id, "status": "completed", "steps": ["validation", "processing", "enrichment", "storage"]}


@app.get("/users/{user_id}")
async def get_user(user_id: int):
    with tracer.start_as_current_span("get_user", attributes={"user.id": user_id}) as span:
        await asyncio.sleep(random.uniform(0.01, 0.15))
        if random.random() < ERROR_RATE:
            error_msg = f"Database timeout fetching user {user_id}"
            logger.error(error_msg)
            span.set_status(StatusCode.ERROR, error_msg)
            span.record_exception(TimeoutError(error_msg))
            ERROR_COUNT.labels(endpoint="/users", error_type="TimeoutError").inc()
            raise HTTPException(status_code=503, detail=error_msg)

        user = random.choice(SIMULATED_USERS)
        logger.info("Fetched user %d: %s", user_id, user)
        return {"user_id": user_id, "username": user, "email": f"{user}@example.com"}


@app.get("/orders")
async def list_orders():
    with tracer.start_as_current_span("list_orders") as span:
        count = random.randint(1, 50)
        span.set_attribute("order.count", count)
        await asyncio.sleep(random.uniform(0.02, 0.2))

        if random.random() < ERROR_RATE:
            error_msg = "Failed to retrieve orders — cache miss"
            logger.error(error_msg)
            span.set_status(StatusCode.ERROR, error_msg)
            span.record_exception(RuntimeError(error_msg))
            ERROR_COUNT.labels(endpoint="/orders", error_type="RuntimeError").inc()
            raise HTTPException(status_code=500, detail=error_msg)

        logger.info("Retrieved %d orders", count)
        return {
            "orders": [
                {"id": str(uuid.uuid4()), "user": random.choice(SIMULATED_USERS), "amount": round(random.uniform(10, 500), 2)}
                for _ in range(min(count, 10))
            ],
            "total": count,
        }


@app.get("/metrics")
async def metrics():
    return Response(content=generate_latest(), media_type=CONTENT_TYPE_LATEST)
