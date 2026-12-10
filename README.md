
# Simple Drive

A Ruby on Rails REST API for storing and retrieving binary objects (blobs) using configurable storage backends.

## Features

- Upload and retrieve blobs through a REST API.
- Support for four storage backends:
  - Local file system
  - Database
  - Amazon S3-compatible storage
  - FTP
- Bearer token authentication.
- Strict Base64 validation.
- Unique blob identifiers.
- Support for binary data and path-based identifiers.
- Separate storage of metadata and binary data.
- Configurable storage through environment variables.
- Automated unit and integration tests.

## Requirements

- Ruby 3.4.13
- Rails 8.1.4.1
- SQLite3
- Bundler
- An S3-compatible service when using the S3 backend
- An FTP server when using the FTP backend

## Installation

Install the project dependencies:

```bash
bundle install
```

Prepare the database:

```bash
bin/rails db:prepare
```

Generate an API authentication token:

```bash
export API_TOKEN="$(ruby -rsecurerandom -e 'puts SecureRandom.hex(32)')"
```

Configure the desired storage backend using the instructions below.

Start the Rails server:

```bash
bin/rails server
```

The API will be available at:

http://localhost:3000

Use the same API token for the server and all authenticated API requests. If requests are sent from a separate terminal, configure the same token in that terminal.

## Storage Configuration

The storage backend is selected using the `STORAGE_BACKEND` environment variable.

### 1. Local File System

```bash
export STORAGE_BACKEND=local
```

The default storage directory is `storage/blobs`.

A custom storage directory can be configured:

```bash
export LOCAL_STORAGE_PATH="/path/to/storage"
```

The storage directory is created automatically if it does not exist.

Local storage is the default backend when `STORAGE_BACKEND` is not specified.

### 2. Database

```bash
export STORAGE_BACKEND=database
```

Binary data is stored in the `stored_blobs` table, separately from the metadata stored in the `blobs` table.

### 3. S3-Compatible Storage

```bash
export STORAGE_BACKEND=s3
export S3_ENDPOINT="http://127.0.0.1:9000"
export AWS_BUCKET="simple-drive"
export AWS_REGION="us-east-1"
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
```

The S3-compatible service must be running, and the configured bucket must exist before using this backend.

Replace the example endpoint and credentials with the appropriate values for your storage provider.

S3 requests are implemented directly using Ruby's Net::HTTP and AWS Signature Version 4 authentication, without using an S3 SDK or third-party S3 library.

The S3 backend was tested using MinIO.

### 4. FTP Storage (Bonus)

```bash
export STORAGE_BACKEND=ftp
export FTP_HOST="127.0.0.1"
export FTP_PORT="2121"
export FTP_USERNAME="your-ftp-username"
export FTP_PASSWORD="your-ftp-password"
export FTP_DIRECTORY="/"
```

The FTP server must be running, and the configured directory must exist and be accessible to the FTP user.

The FTP user must have permission to upload, retrieve and delete files.

The FTP backend uses Ruby's Net::FTP library and supports binary file transfers through passive mode.

The FTP backend was tested using a local FTP server provided by pyftpdlib.

Standard FTP does not encrypt credentials or transferred data. It should only be used in trusted environments.

Restart the Rails server after changing environment variables.

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| API_TOKEN | API authentication token | Required |
| STORAGE_BACKEND | Storage backend selection | local |
| LOCAL_STORAGE_PATH | Local storage directory | storage/blobs |
| S3_ENDPOINT | S3-compatible server URL | Required for S3 |
| AWS_BUCKET | S3 bucket name | Required for S3 |
| AWS_REGION | S3 region | Required for S3 |
| AWS_ACCESS_KEY_ID | S3 access key | Required for S3 |
| AWS_SECRET_ACCESS_KEY | S3 secret key | Required for S3 |
| FTP_HOST | FTP server hostname | Required for FTP |
| FTP_PORT | FTP server port | 21 |
| FTP_USERNAME | FTP username | Required for FTP |
| FTP_PASSWORD | FTP password | Required for FTP |
| FTP_DIRECTORY | FTP storage directory | / |
| RUN_S3_TESTS | Enable S3 integration tests | Disabled |
| RUN_FTP_TESTS | Enable FTP integration tests | Disabled |

Supported values for `STORAGE_BACKEND` are:

- `local`
- `database`
- `s3`
- `ftp`

## API Endpoints

All blob API requests require the following authorization header:

```text
Authorization: Bearer <API_TOKEN>
```

### Upload a Blob

**POST /v1/blobs**

Example request:

```bash
curl -X POST http://localhost:3000/v1/blobs \
  -H "Authorization: Bearer $API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"id":"example","data":"SGVsbG8="}'
```

Request body:

```json
{
  "id": "example",
  "data": "SGVsbG8="
}
```

The identifier must be a non-empty, unique string.

The data must be a valid Base64-encoded string.

A successful upload returns HTTP status `201 Created`.

Example response:

```json
{
  "id": "example"
}
```

### Retrieve a Blob

**GET /v1/blobs/:id**

Example request:

```bash
curl http://localhost:3000/v1/blobs/example \
  -H "Authorization: Bearer $API_TOKEN"
```

A successful retrieval returns HTTP status `200 OK`.

Example response:

```json
{
  "id": "example",
  "data": "SGVsbG8=",
  "size": "5",
  "created_at": "2026-12-09T12:00:00Z"
}
```

The size represents the original binary data size in bytes, rather than the length of the Base64-encoded string.

The creation timestamp is returned in UTC using ISO 8601 format.

### Path-Based Identifiers

Identifiers can also contain path-like values.

Example upload:

```bash
curl -X POST http://localhost:3000/v1/blobs \
  -H "Authorization: Bearer $API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"id":"documents/report.txt","data":"SGVsbG8="}'
```

Example retrieval:

```bash
curl http://localhost:3000/v1/blobs/documents/report.txt \
  -H "Authorization: Bearer $API_TOKEN"
```

Identifiers are treated as logical identifiers and are not used directly as physical storage paths.

## HTTP Status Codes

| Status | Description |
|--------|-------------|
| 200 | Blob retrieved successfully |
| 201 | Blob created successfully |
| 400 | Invalid request or invalid Base64 data |
| 401 | Unauthorized request |
| 404 | Blob not found |
| 409 | Duplicate blob identifier |
| 500 | Internal server or storage error |

## Project Structure

```text
app/
  controllers/
    blobs_controller.rb
  models/
    blob.rb
    stored_blob.rb
  services/
    storage/
      base.rb
      factory.rb
      local.rb
      database.rb
      s3.rb
      ftp.rb
config/
  routes.rb
db/
  migrate/
  schema.rb
test/
  integration/
    blobs_test.rb
  services/
    storage/
      local_test.rb
      database_test.rb
      s3_test.rb
      ftp_test.rb
```

## Architecture

The application separates API request handling, metadata management and storage operations.

### Controller

The `BlobsController` handles authentication, request validation, Base64 encoding and decoding, storage operations and API responses.

### Storage Interface

The `Storage::Base` class defines a common interface for all storage backends:

- `store(key, data)`
- `retrieve(key)`
- `delete(key)`

Each storage backend implements these methods independently.

### Storage Factory

The `Storage::Factory` selects and creates the appropriate storage backend based on the configured environment variable.

The available implementations are:

- `Storage::Local`
- `Storage::Database`
- `Storage::S3`
- `Storage::Ftp`

This design allows additional storage backends to be introduced without modifying the API controller or the common storage interface.

### Application Flow

```text
Client
  |
  v
BlobsController
  |
  v
Storage::Factory
  |
  +-- Local File System
  +-- Database
  +-- S3-Compatible Storage
  +-- FTP
```

When a blob is uploaded:

1. The request is authenticated.
2. The identifier and Base64 data are validated.
3. Duplicate identifiers are checked.
4. A unique UUID storage key is generated.
5. The binary data is stored using the selected backend.
6. Blob metadata is saved in the database.
7. A response is returned to the client.

When a blob is retrieved:

1. The request is authenticated.
2. The blob metadata is retrieved from the database.
3. The original storage backend is selected.
4. The binary data is retrieved.
5. The data is encoded using Base64.
6. The response is returned with the blob metadata.

### Database Design

The `blobs` table stores metadata:

- Unique blob identifier
- Original binary size
- Storage backend
- Storage key
- Creation timestamp
- Update timestamp

The `stored_blobs` table stores binary data when the database backend is selected:

- Unique storage key
- Binary data
- Creation timestamp
- Update timestamp

Existing blobs are retrieved using their original storage backend, even if the default storage backend has changed.

The configuration for the original backend must remain available to retrieve its stored blobs.

## Security

The application includes the following security measures:

- Bearer token authentication.
- Constant-time token comparison.
- Strict Base64 validation.
- Unique identifier enforcement at the database level.
- Generated UUID storage keys.
- Local and FTP storage key validation to prevent unsafe file paths.
- Sensitive configuration through environment variables.
- Blob payload filtering from request logs.
- Suppression of SQL debug logging during binary data insertion.
- AWS Signature Version 4 authentication for S3 requests.
- Connection and read timeouts for remote storage services.
- Generic API error responses for unexpected storage failures.

Credentials and authentication tokens should never be committed to version control.

HTTPS should be used in production for API requests and S3 connections.

Standard FTP is unencrypted and is not recommended for transferring sensitive data over untrusted networks.

## Error Handling

The application validates incoming requests before storing binary data.

Duplicate identifiers are rejected with HTTP status `409 Conflict`.

If metadata creation fails after a successful storage operation, the application attempts to remove the stored binary data.

Unexpected storage or server errors return a generic HTTP `500` response without exposing internal exception details to the client.

## Testing

Run the automated test suite:

```bash
bin/rails test
```

S3 and FTP tests are skipped by default because they require external storage services.

### S3 Tests

Configure a running S3-compatible service, create the required bucket and set the S3 environment variables.

Run:

```bash
RUN_S3_TESTS=true bin/rails test test/services/storage/s3_test.rb
```

### FTP Tests

Configure a running FTP server and set the FTP environment variables.

Run:

```bash
RUN_FTP_TESTS=true bin/rails test test/services/storage/ftp_test.rb
```

### Complete Test Suite

To run all tests, ensure that both S3 and FTP services are running and their environment variables are configured.

Run:

```bash
RUN_S3_TESTS=true RUN_FTP_TESTS=true bin/rails test
```

### Test Coverage

The automated tests cover:

- Local storage operations.
- Database storage operations.
- S3 storage operations.
- FTP storage operations.
- Blob upload and retrieval.
- Missing authentication tokens.
- Invalid authentication tokens.
- Invalid Base64 data.
- Duplicate identifiers.
- Missing request parameters.
- Nonexistent blobs.
- Binary data preservation.
- Path-based identifiers.
- Invalid local storage keys.
- Invalid FTP storage keys.

### Final Test Results

The complete test suite was executed successfully with MinIO and the local FTP server running.

| Test category | Tests |
|---------------|-------|
| Local storage | 5 |
| Database storage | 4 |
| S3 storage | 4 |
| FTP storage | 5 |
| API integration | 11 |
| Total | 29 |

```text
29 runs, 43 assertions, 0 failures, 0 errors, 0 skips
```

All 29 automated tests passed.

## Bonus Features

### FTP Storage Backend

An additional FTP storage backend is implemented using the same common storage interface as the required storage backends.

FTP supports uploading, retrieving and deleting binary files through a configurable FTP server.

### Automated Testing

Unit and integration tests are provided for storage operations and API functionality.

External storage tests can be enabled independently through environment variables.

## Limitations

- S3 compatibility has been tested using MinIO but has not been independently verified with other S3 providers.
- FTP compatibility has been tested using a local pyftpdlib server.
- Standard FTP does not provide encryption.
- Storage operations and database metadata operations are not fully atomic across all storage backends.
- The application currently uses a shared Bearer token for authentication.
- Blob payloads are processed in memory, which may limit suitability for very large files.
