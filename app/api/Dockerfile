FROM golang:1.23-alpine AS builder

WORKDIR /app
COPY main.go .
RUN go build -o server main.go

FROM alpine:latest

COPY --from=builder /app/server /server

EXPOSE 8080

CMD ["/server"]
