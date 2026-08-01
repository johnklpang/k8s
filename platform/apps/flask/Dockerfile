FROM registry.corp.local/library/python:3.13-slim
WORKDIR /app
COPY src/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY src/ .
ENV PORT=5000
USER 1000
EXPOSE 5000
CMD ["python", "app.py"]
