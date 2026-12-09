# Career Portal Backend

Spring Boot backend scaffold using Java 17 and Maven.

## Run

From this directory, start the application with:

```shell
mvn spring-boot:run
```

The application listens on port 8080 by default.

## Test

```shell
mvn test
```

## Docker

Build and run the container with:

```shell
docker build -t careerportal-backend .
docker run --rm -p 8080:8080 careerportal-backend
```
