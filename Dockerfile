# Dockerfile for the notes app.
FROM python:3.13-slim

# Python settings for containers: write no .pyc files, and print output at once.
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

# Create an ordinary user called appuser so the app does not run as root.
RUN useradd --create-home appuser

# All of the app's files go in /app inside the image.
WORKDIR /app

# Copy requirements.txt first to reuse the pip install layer when only app.py changes.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy only the application file.
COPY app.py .

# Switch to appuser, so the app does not run as root.
USER appuser

# The app listens on port 8000 (its PORT setting).
EXPOSE 8000

# The command the container runs when it starts.
CMD ["python", "app.py"]
