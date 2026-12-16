<?php

namespace App\Enums;

enum UserType: string
{
    case Customer = 'customer';
    case StoreStaff = 'store_staff';
    case Driver = 'driver';
    case Admin = 'admin';
}
