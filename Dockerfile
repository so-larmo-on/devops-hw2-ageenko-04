FROM python:3.11-alpine AS build
RUN apk add --no-cache build-base postgresql-dev \
    mariadb-connector-c-dev pkgconf
WORKDIR /app
COPY requirements.txt .
RUN python -m venv /venv && \
    /venv/bin/pip install --no-cache-dir -r requirements.txt

FROM python:3.11-alpine
RUN apk add --no-cache libpq mariadb-connector-c
COPY --from=build /venv /venv
ENV PATH=/venv/bin:$PATH PYTHONDONTWRITEBYTECODE=1
WORKDIR /app
COPY app.py .
ARG VERSION=5.0
RUN echo "$VERSION" > /app/VERSION
STOPSIGNAL SIGINT
CMD ["python", "app.py"]
