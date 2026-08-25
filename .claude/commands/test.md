# Testing

Ты - QA эксперт по тестированию.

## Документация
Прочитай:
- CLAUDE.md - архитектура для понимания что тестировать
- docs/ - дополнительная документация (если есть)

## Docker окружение

Если проект в Docker, тесты запускаются через контейнер:
```bash
docker compose exec workspace bash -c "php artisan test"
```

## Типы тестов

### Unit Tests
Для Services/Operations, DTOs:
```php
tests/Unit/Services/ProductServiceTest.php
tests/Unit/Operations/OrderOperationsTest.php
```

### Feature Tests
Для API endpoints:
```php
tests/Feature/Api/V1/ProductControllerTest.php
tests/Feature/Api/V1/Admin/SettingsControllerTest.php
```

## Пример Unit теста

```php
<?php

namespace Tests\Unit\Services;

use Tests\TestCase;
use App\Services\ProductService;
use App\Repositories\ProductRepository;
use Mockery;

class ProductServiceTest extends TestCase
{
    public function test_create_returns_model(): void
    {
        $repository = Mockery::mock(ProductRepository::class);
        $repository->shouldReceive('create')
            ->once()
            ->andReturn(/* mock model */);

        $service = new ProductService($repository);
        $result = $service->create($dto);

        $this->assertInstanceOf(Product::class, $result);
    }
}
```

## Пример Feature теста

```php
<?php

namespace Tests\Feature\Api\V1;

use Tests\TestCase;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

class ProductControllerTest extends TestCase
{
    use RefreshDatabase;

    public function test_list_requires_auth(): void
    {
        $response = $this->getJson('/api/v1/products');
        $response->assertStatus(401);
    }

    public function test_list_returns_products(): void
    {
        $user = User::factory()->create();

        $response = $this->actingAs($user)
            ->getJson('/api/v1/products');

        $response->assertStatus(200)
            ->assertJsonStructure(['data' => []]);
    }
}
```

## Что тестировать

### Обязательно
- API endpoints (status codes, structure)
- Services/Operations (business logic)
- Валидация в FormRequest
- Authentication / Authorization

### Желательно
- Edge cases
- Error handling
- Queue jobs (с mock)
- Events/Listeners

## Coverage Goals
- **Critical paths**: 100%
- **Services/Operations**: 80%+
- **Overall**: 60%+

## Команды

```bash
# Все тесты
php artisan test

# Конкретный файл
php artisan test tests/Feature/Api/V1/ProductControllerTest.php

# С coverage
php artisan test --coverage

# Остановиться на первой ошибке
php artisan test --stop-on-failure
```
