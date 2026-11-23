### Como utilizar com a CLI `sail`

Você pode subir ou gerenciar o container utilizando tanto `smtp` quanto `mailpit`:

```bash
# Iniciar o Mailpit em background
sail server smtp up -d
# ou
sail server mailpit up -d

# Visualizar logs
sail server smtp logs -f

# Parar o serviço
sail server smtp down
```

- **Web UI / Dashboard**: [http://localhost:8025](http://localhost:8025)
- **Porta SMTP (Host)**: `localhost:1025`
- **Host na rede Docker (`proxy`)**: `mailpit` ou `mailpit.sail` na porta `1025`

---

### Exemplo de configuração nos projetos (ex: Laravel `.env`)

```env
MAIL_MAILER=smtp
MAIL_HOST=mailpit
MAIL_PORT=1025
MAIL_USERNAME=null
MAIL_PASSWORD=null
MAIL_ENCRYPTION=null
MAIL_FROM_ADDRESS="no-reply@example.com"
MAIL_FROM_NAME="${APP_NAME}"
```
