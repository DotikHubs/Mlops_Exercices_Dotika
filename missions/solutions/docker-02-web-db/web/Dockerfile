FROM python:3.12-slim

WORKDIR /app

# requirements.txt AVANT le reste : cette couche n'est reconstruite que si les
# dépendances changent. Modifier app.py ne relance pas le pip install.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

EXPOSE 5000
CMD ["python", "app.py"]
