<?php

declare(strict_types=1);

namespace XS2EventProxy\Service;

/** An order failed the server's price check. The message is safe to show the customer; the code is the HTTP status. */
class PriceException extends \RuntimeException
{
}
