from typing import Any, Dict

from fastapi import FastAPI, Request, HTTPException
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import ValidationError
from pymongo.errors import PyMongoError


ERROR_DEFAULT_CODE = "INTERNAL_ERROR"


def _error_response(status_code: int, error_code: str, message: str) -> JSONResponse:
    return JSONResponse(
        status_code=status_code,
        content={
            "success": False,
            "error_code": error_code,
            "message": message,
        },
    )


def init_exception_handlers(app: FastAPI) -> None:
    """Подключает глобальные обработчики ошибок к FastAPI приложению."""

    @app.exception_handler(HTTPException)
    async def http_exception_handler(
        request: Request, exc: HTTPException
    ) -> JSONResponse:  # type: ignore[override]
        error_code = f"HTTP_{exc.status_code}"
        message = str(exc.detail) if exc.detail else "HTTP error"
        return _error_response(exc.status_code, error_code, message)

    @app.exception_handler(RequestValidationError)
    async def request_validation_exception_handler(
        request: Request, exc: RequestValidationError
    ) -> JSONResponse:  # type: ignore[override]
        return _error_response(
            status_code=422,
            error_code="VALIDATION_ERROR",
            message="Invalid request data",
        )

    @app.exception_handler(ValidationError)
    async def pydantic_validation_exception_handler(
        request: Request, exc: ValidationError
    ) -> JSONResponse:  # type: ignore[override]
        return _error_response(
            status_code=422,
            error_code="VALIDATION_ERROR",
            message="Invalid data",
        )

    @app.exception_handler(PyMongoError)
    async def pymongo_exception_handler(
        request: Request, exc: PyMongoError
    ) -> JSONResponse:  # type: ignore[override]
        return _error_response(
            status_code=500,
            error_code="DATABASE_ERROR",
            message="Database error",
        )

    @app.exception_handler(Exception)
    async def generic_exception_handler(
        request: Request, exc: Exception
    ) -> JSONResponse:  # type: ignore[override]
        return _error_response(
            status_code=500,
            error_code=ERROR_DEFAULT_CODE,
            message="Unexpected server error",
        )
