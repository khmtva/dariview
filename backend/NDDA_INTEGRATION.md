# NDDA Integration Documentation

## Overview

This document describes the integration with the NDDA (ndda.kz) API - the State Register of Medicines of the Republic of Kazakhstan.

## Features

### 1. NDDA Client Service (`app/services/ndda_service.py`)
- **Purpose**: Direct communication with NDDA API
- **Endpoints Available**:
  - `/Medicine` - Medicines (trade name, INN, manufacturer, etc.)
  - `/IntNames` - International Nonproprietary Names (INN)
  - `/DrugTypes` - Drug types
  - `/Dosage` - Dosage forms
  - `/Measures` - Units of measurement

### 2. NDDA Integration Service (`app/services/ndda_integration_service.py`)
- **Purpose**: Integration between NDDA API and local database
- **Features**:
  - Sync medicines from NDDA to local MongoDB
  - Search medicines in both local DB and NDDA
  - Get medicine by ID (local or NDDA)
  - Retrieve reference data

### 3. API Endpoints

#### Search Medicines
```
GET /api/v1/medicines/search?q={query}&page={page}&per_page={per_page}&use_ndda={bool}
```

#### Sync NDDA Data
```
POST /api/v1/medicines/sync-ndda?limit={limit}
```

#### Get Reference Data
```
GET /api/v1/medicines/reference-data
```

#### Get Medicine by ID
```
GET /api/v1/medicines/{medicine_id}
```

## Usage Examples

### 1. Initial Synchronization

Run the sync script to populate your local database:
```bash
cd backend
python sync_ndka_script.py
```

### 2. API Usage

#### Search Medicines
```bash
curl "http://localhost:8008/api/v1/medicines/search?q=аспирин&use_ndda=true"
```

#### Sync Data
```bash
curl -X POST "http://localhost:8008/api/v1/medicines/sync-ndda?limit=100"
```

#### Get Reference Data
```bash
curl "http://localhost:8008/api/v1/medicines/reference-data"
```

## Database Schema

The Medicine model has been extended with NDDA-specific fields:

```python
ndda_id: Optional[str] = Field(None, description="ID из реестра NDDA")
int_name: Optional[str] = Field(None, description="Международное непатентованное название")
dosage_form: Optional[str] = Field(None, description="Лекарственная форма")
```

## Configuration

The NDDA integration uses the following configuration:
- **Base URL**: `https://www.ndda.kz/api`
- **Timeout**: 30 seconds (configurable)
- **Rate Limiting**: Built-in error handling for HTTP errors

## Error Handling

The integration includes comprehensive error handling:
- HTTP status errors
- Network request errors
- Data parsing errors
- Database connection errors

All errors are logged using the `loguru` logger.

## Performance Considerations

1. **Caching**: Local database serves as cache for NDDA data
2. **Pagination**: Search results are paginated
3. **Async Operations**: All operations are asynchronous
4. **Batch Processing**: Sync operations support batch limits

## Testing

To test the integration:

1. Start the backend server
2. Run the sync script
3. Test search functionality
4. Verify reference data retrieval

## Troubleshooting

### Common Issues

1. **Connection Timeout**: Increase timeout in NDDAClient
2. **Empty Results**: Check NDDA API availability
3. **Database Errors**: Verify MongoDB connection
4. **Import Errors**: Ensure all dependencies are installed

### Logs

Check the application logs for detailed error information:
```bash
tail -f logs/app.log
```

## Future Enhancements

1. **Automatic Sync**: Scheduled synchronization
2. **Real-time Updates**: Webhook integration
3. **Enhanced Search**: Fuzzy matching
4. **Caching Strategy**: Redis integration for performance
