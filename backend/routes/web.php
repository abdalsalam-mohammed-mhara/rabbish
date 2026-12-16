<?php

use Illuminate\Support\Facades\Route;

Route::get('/', fn () => response()->json(['name' => 'Rabbish API', 'version' => 'v1', 'docs' => 'docs/ARCHITECTURE.md']));
