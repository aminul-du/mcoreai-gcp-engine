FROM python:3.12-slim
RUN useradd -m -u 10001 mcoreai
WORKDIR /app
COPY app.py .
USER mcoreai
EXPOSE 8080
CMD ["python3", "app.py"]
