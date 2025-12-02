import { Injectable, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, tap } from 'rxjs';
import { environment } from '../../environments/environment';

export interface LoginCredentials {
  username: string;
  password: string;
  client_id: string;
  scope: string;
}

export interface AuthResponse {
  access_token: string;
  token_type: string;
  expires_in: number;
  scope: string;
  created_at: number;
}

@Injectable({
  providedIn: 'root'
})
export class AuthService {
  private apiUrl = environment.apiUrl;
  private tokenKey = 'access_token';

  isAuthenticated = signal(false);

  constructor(private http: HttpClient) {
    this.checkAuthentication();
  }

  private checkAuthentication(): void {
    const token = this.getToken();
    this.isAuthenticated.set(!!token);
  }

  login(username: string, password: string): Observable<AuthResponse> {
    const credentials: LoginCredentials = {
      username,
      password,
      client_id: 'I2UFsQ8gX2ilUKSTIDojVRaCDwybGmt5_kgQsipC7dU',
      scope: 'admin'
    };

    const body = {
      grant_type: 'password',
      ...credentials
    };

    return this.http.post<AuthResponse>(`${this.apiUrl}/spree_oauth/token`, body)
      .pipe(
        tap(response => {
          this.setToken(response.access_token);
          this.isAuthenticated.set(true);
        })
      );
  }

  logout(): void {
    localStorage.removeItem(this.tokenKey);
    this.isAuthenticated.set(false);
  }

  getToken(): string | null {
    return localStorage.getItem(this.tokenKey);
  }

  private setToken(token: string): void {
    localStorage.setItem(this.tokenKey, token);
  }
}
