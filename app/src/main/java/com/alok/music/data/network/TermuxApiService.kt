package com.alok.music.data.network

import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import retrofit2.http.GET
import retrofit2.http.Query

data class TermuxSearchResponse(
    val title: String,
    val path: String
)

interface TermuxApiService {
    @GET("search")
    suspend fun searchSong(@Query("song") query: String): TermuxSearchResponse

    companion object {
        private const val BASE_URL = "http://127.0.0.1:8000/"

        fun create(): TermuxApiService {
            return Retrofit.Builder()
                .baseUrl(BASE_URL)
                .addConverterFactory(GsonConverterFactory.create())
                .build()
                .create(TermuxApiService::class.java)
        }
    }
}
