FROM golang:1.23-alpine AS build
WORKDIR /src
COPY go.mod ./
COPY mock ./mock
COPY bench ./bench
RUN CGO_ENABLED=0 go build -o /out/mock ./mock && CGO_ENABLED=0 go build -o /out/bench ./bench

FROM alpine:3.20
COPY --from=build /out/ /usr/local/bin/
ENTRYPOINT ["mock"]
