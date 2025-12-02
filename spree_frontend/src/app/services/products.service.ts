import { Injectable } from '@angular/core';
import { HttpClient, HttpHeaders } from '@angular/common/http';
import { Observable } from 'rxjs';
import { AuthService } from './auth.service';
import { environment } from '../../environments/environment';

export interface ProductAttributes {
  name: string;
  description: string | null;
  available_on: string;
  deleted_at: string | null;
  slug: string;
  meta_description: string;
  meta_keywords: string | null;
  created_at: string;
  updated_at: string;
  promotionable: boolean;
  meta_title: string | null;
  discontinue_on: string | null;
  public_metadata: Record<string, any>;
  private_metadata: Record<string, any>;
  status: string;
  make_active_at: string | null;
  display_price: string;
  display_compare_at_price: string | null;
  purchasable: boolean;
  in_stock: boolean;
  backorderable: boolean;
  available: boolean;
  currency: string;
  price: string;
  compare_at_price: string | null;
}

export interface Product {
  id: string;
  type: string;
  attributes: ProductAttributes;
  relationships: any;
}

export interface ProductsResponse {
  data: Product[];
  meta: {
    count: number;
    total_count: number;
    total_pages: number;
  };
  links: {
    self: string;
    next: string;
    prev: string;
    last: string;
    first: string;
  };
}

export interface CreateProductRequest {
  product: {
    name: string;
    price: string;
    cost_price: string;
    available_on: string;
    slug: string;
    meta_description: string;
    shipping_category_id: number;
  };
}

export interface CreateProductResponse {
  data: Product;
}

@Injectable({
  providedIn: 'root'
})
export class ProductsService {
  private apiUrl = environment.apiUrl + '/api/v2/platform';

  constructor(
    private http: HttpClient,
    private authService: AuthService
  ) {}

  private getHeaders(): HttpHeaders {
    const token = this.authService.getToken();
    return new HttpHeaders({
      'Authorization': `Bearer ${token}`,
      'Content-Type': 'application/json'
    });
  }

  getProducts(): Observable<ProductsResponse> {
    return this.http.get<ProductsResponse>(`${this.apiUrl}/products`, {
      headers: this.getHeaders()
    });
  }

  createProduct(productData: CreateProductRequest): Observable<CreateProductResponse> {
    return this.http.post<CreateProductResponse>(
      `${this.apiUrl}/products`,
      productData,
      { headers: this.getHeaders() }
    );
  }
}
